'use strict';

// Security contract for the plugin: what it may execute, which hosts it may
// reach and how it opens links. A change that widens any of these lists has to
// be made here on purpose, in review, instead of slipping in with a feature.

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { describe, it } = require('node:test');
const { REPO_ROOT, PLUGIN_DIR, loadQmlJs } = require('../helpers/load_qml_js');

const ALLOWED_PROGRAMS = new Set([
  'cava', // optional equalizer
  'curl', // iCal download, URL passed through stdin
  'date', // time zone conversion through `env TZ=...`
  'dbus-monitor', // read-only notification observer
  'env',
  'hyprctl', // reload/configerrors after the optional shortcut integration
  'mkdir', // config, state and cache directories
  'notify-send', // water reminder actions
  'omarchy', // audio sink, plugin enable/disable, bar placement, cava install
  'omarchy-capture-screenrecording', // presentation auto-detect (status only)
  'pw-play', // alert sounds
  'secret-tool', // iCal links in the system keyring
  'test', // file existence probes
]);
const SHELL_INTERPRETERS = ['sh', 'bash', 'zsh', 'fish', 'dash', 'python', 'python3', 'node', 'perl'];
const ALLOWED_HOSTS = new Set(['api.open-meteo.com', 'geocoding-api.open-meteo.com', 'ipwho.is']);
const HTTP_CLIENT_FILES = new Set(['IslandWeather.qml', 'CitySearch.qml']);

function sources(predicate) {
  const out = [];
  const walk = (dir) => {
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
      const full = path.join(dir, entry.name);
      if (entry.isDirectory()) walk(full);
      else if (predicate(full)) out.push({ file: full, rel: path.relative(REPO_ROOT, full), src: fs.readFileSync(full, 'utf8') });
    }
  };
  walk(PLUGIN_DIR);
  return out;
}
const code = sources((p) => p.endsWith('.qml') || p.endsWith('.js'));
const lineOf = (src, index) => src.slice(0, index).split('\n').length;

describe('Security contracts', () => {
  it('runs only allow-listed programs, always as an argv array and never through a shell', () => {
    const programs = [];
    const violations = [];
    // Every argv literal: `command: [...]`, `x.command = [...]` and the command
    // tables that HostIntegration feeds into a Process.
    const argvRegex = /\[\s*"([A-Za-z0-9._-]+)"\s*,[^\]\n]*\]/g;
    for (const { rel, src } of code) {
      const processFile = /\bProcess\s*\{/.test(src);
      for (const match of src.matchAll(/\bcommand\s*[:=]\s*(.+)/g)) {
        const value = match[1].trim();
        const line = lineOf(src, match.index);
        if (value.startsWith('commands[')) continue; // HostIntegration table, checked below
        if (!value.startsWith('[')) violations.push(`${rel}:${line} command is not an argv array literal: ${value.slice(0, 60)}`);
      }
      if (!processFile && !/\.command\s*=/.test(src)) continue;
      for (const match of src.matchAll(argvRegex)) {
        const program = match[1];
        const line = lineOf(src, match.index);
        if (!/command|commands|\[\s*\[/.test(src.slice(Math.max(0, match.index - 200), match.index + 1))) continue;
        programs.push(program);
        if (!ALLOWED_PROGRAMS.has(program)) violations.push(`${rel}:${line} runs "${program}", which is not allow-listed`);
        if (SHELL_INTERPRETERS.includes(program) || /"-c"/.test(match[0])) violations.push(`${rel}:${line} uses a shell: ${match[0]}`);
      }
      if (/execDetached|Qt\.createQmlObject|\beval\s*\(|new\s+Function\s*\(|Qt\.include\s*\(/.test(src))
        violations.push(`${rel} uses dynamic code execution`);
    }
    assert.deepEqual(violations, [], violations.join('\n'));
    // The scan must actually see the plugin's processes, or it proves nothing.
    for (const expected of ['curl', 'secret-tool', 'hyprctl', 'notify-send', 'pw-play'])
      assert.ok(programs.includes(expected), `scanner did not find the ${expected} call`);
  });

  it('downloads iCal only over HTTPS with limits, keeping the URL out of the process arguments', () => {
    const feed = code.find((s) => s.rel.endsWith('AgendaFeed.qml')).src;
    const curl = feed.match(/command:\s*\["curl"[^\]]*\]/);
    assert.ok(curl, 'curl invocation not found');
    for (const flag of ['"--proto","=https"', '"--proto-redir","=https"', '"--max-redirs"', '"--max-time"', '"--max-filesize"', '"--config","-"'])
      assert.ok(curl[0].includes(flag), `curl is missing ${flag}`);
    assert.ok(!/https?:\/\//.test(curl[0]), 'the iCal URL must not be an argument');
    assert.match(feed, /secret-tool","store"/, 'iCal links must be stored in the keyring');
  });

  it('talks only to allow-listed HTTPS hosts', () => {
    const violations = [];
    for (const { rel, src } of code) {
      for (const match of src.matchAll(/\b(https?):\/\/([A-Za-z0-9.-]+)/g)) {
        const [whole, scheme, host] = match;
        const line = lineOf(src, match.index);
        if (/example\.(com|invalid)|^…$/.test(host)) continue;
        if (scheme !== 'https') violations.push(`${rel}:${line} plain HTTP: ${whole}`);
        else if (!ALLOWED_HOSTS.has(host)) violations.push(`${rel}:${line} host not allow-listed: ${host}`);
      }
      if (/new XMLHttpRequest\s*\(/.test(src) && !HTTP_CLIENT_FILES.has(path.basename(rel)))
        violations.push(`${rel} opens network requests outside the weather/city search clients`);
    }
    assert.deepEqual(violations, [], violations.join('\n'));
  });

  it('opens external links only after the HTTPS sanitizer', () => {
    const violations = [];
    for (const { rel, src } of code) {
      for (const match of src.matchAll(/Qt\.openUrlExternally\(\s*([A-Za-z_$][\w$.]*)\s*\)/g)) {
        const name = match[1].split('.').pop();
        const defined = new RegExp(`\\b${name}\\s*[:=][^\\n]*httpsUrl\\(`).test(src);
        if (!defined) violations.push(`${rel}:${lineOf(src, match.index)} opens "${match[1]}" without Description.httpsUrl`);
      }
      if (/Qt\.openUrlExternally\(\s*["'`]/.test(src)) violations.push(`${rel} opens a literal URL`);
      for (const match of src.matchAll(/Qt\.openUrlExternally\((?!\s*[A-Za-z_$][\w$.]*\s*\))/g))
        violations.push(`${rel}:${lineOf(src, match.index)} opens an expression; assign it from Description.httpsUrl first`);
    }
    assert.deepEqual(violations, [], violations.join('\n'));

    const description = loadQmlJs('AgendaDescription.js');
    for (const unsafe of ['javascript:alert(1)', 'file:///etc/passwd', 'http://meet.example.com/x', 'data:text/html,x', ''])
      assert.ok(!description.httpsUrl(unsafe), `httpsUrl accepted ${unsafe}`);
    assert.equal(description.httpsUrl('https://meet.google.com/abc-defg-hij'), 'https://meet.google.com/abc-defg-hij');
  });

  it('ships no symlinks, binaries or hidden files inside the plugin folder', () => {
    const bad = [];
    const walk = (dir) => {
      for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
        const full = path.join(dir, entry.name);
        const rel = path.relative(REPO_ROOT, full);
        if (entry.isSymbolicLink()) bad.push(`${rel} is a symlink`);
        else if (entry.name.startsWith('.')) bad.push(`${rel} is hidden`);
        else if (entry.isDirectory()) walk(full);
        else if (!/\.(qml|js|json|conf|svg)$/.test(entry.name)) bad.push(`${rel} has an unexpected file type`);
        else if (fs.statSync(full).mode & 0o111) bad.push(`${rel} is executable`);
      }
    };
    walk(PLUGIN_DIR);
    assert.deepEqual(bad, [], bad.join('\n'));
  });
});
