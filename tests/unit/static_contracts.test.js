'use strict';

const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { describe, it } = require('node:test');
const { REPO_ROOT, PLUGIN_DIR } = require('../helpers/load_qml_js');

const PLUGIN_ID = 'iurynathan.island-settings';

function walkFiles(dir, predicate = () => true) {
  const results = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isSymbolicLink()) {
      results.push(full);
      continue;
    }
    if (entry.isDirectory()) {
      results.push(...walkFiles(full, predicate));
    } else if (predicate(full)) {
      results.push(full);
    }
  }
  return results;
}

function extractBraceBlock(src, openBraceIndex) {
  let depth = 1;
  let i = openBraceIndex + 1;
  let inSingle = false;
  let inDouble = false;
  while (i < src.length && depth > 0) {
    const ch = src[i];
    const prev = src[i - 1];
    if (ch === "'" && !inDouble && prev !== '\\') inSingle = !inSingle;
    else if (ch === '"' && !inSingle && prev !== '\\') inDouble = !inDouble;
    else if (!inSingle && !inDouble) {
      if (ch === '{') depth++;
      else if (ch === '}') depth--;
    }
    i++;
  }
  return src.slice(openBraceIndex, i);
}

describe('Omarchy plugin manifests & static contracts', () => {
  it('keeps a single root manifest.json (marketplace layout) with valid files and no symlinks', () => {
    const native = JSON.parse(fs.readFileSync(path.join(REPO_ROOT, 'manifest.json'), 'utf8'));
    // The Omarchy marketplace accepts exactly one manifest, at the repository root.
    assert.equal(fs.existsSync(path.join(PLUGIN_DIR, 'manifest.json')), false, 'shell-plugin/manifest.json must not exist');
    for (const field of ['id', 'name', 'version', 'author', 'description', 'license'])
      assert.ok(typeof native[field] === 'string' && native[field].trim(), `manifest.json needs "${field}"`);

    for (const rel of Object.values(native.entryPoints)) {
      const full = path.join(REPO_ROOT, rel);
      assert.equal(fs.statSync(full).isFile(), true, `Missing entryPoint file: ${rel}`);
    }

    const allPluginEntries = walkFiles(PLUGIN_DIR);
    const symlinks = allPluginEntries.filter((p) => fs.lstatSync(p).isSymbolicLink());
    assert.deepEqual(symlinks, [], 'shell-plugin must not contain symlinks');
  });

  it('passes official omarchy plugin validate', () => {
    for (const target of [REPO_ROOT]) {
      const proc = spawnSync('omarchy', ['plugin', 'validate', target], {
        cwd: REPO_ROOT,
        encoding: 'utf8',
      });
      assert.equal(
        proc.status,
        0,
        `omarchy plugin validate failed for ${target}:\n${proc.stdout}\n${proc.stderr}`
      );
    }
  });

  it('maintains identical i18n keys across en, pt, es and covers all static .t() references', () => {
    const catalogs = {};
    for (const lang of ['en', 'pt', 'es']) {
      catalogs[lang] = JSON.parse(
        fs.readFileSync(path.join(PLUGIN_DIR, 'i18n', `${lang}.json`), 'utf8')
      );
      for (const [key, val] of Object.entries(catalogs[lang])) {
        assert.equal(typeof val, 'string', `${lang}.json key "${key}" must be a string`);
        assert.ok(val.trim().length > 0, `${lang}.json key "${key}" must not be empty`);
      }
    }

    const enKeys = Object.keys(catalogs.en).sort();
    assert.deepEqual(Object.keys(catalogs.pt).sort(), enKeys, 'pt.json keys differ from en.json');
    assert.deepEqual(Object.keys(catalogs.es).sort(), enKeys, 'es.json keys differ from en.json');

    const missingRefs = [];
    const sourceFiles = walkFiles(PLUGIN_DIR, (p) => p.endsWith('.qml') || p.endsWith('.js'));
    const callRegex = /\.t\(\s*(["'])([^"']+)\1\s*([,+)])/g;
    for (const file of sourceFiles) {
      const src = fs.readFileSync(file, 'utf8');
      let match;
      while ((match = callRegex.exec(src)) !== null) {
        const key = match[2];
        const delimiter = match[3];
        if (delimiter === '+') continue; // dynamic prefix such as "ical.status." + status
        if (!(key in catalogs.en)) {
          const line = src.slice(0, match.index).split('\n').length;
          missingRefs.push(`${path.relative(REPO_ROOT, file)}:${line} -> "${key}"`);
        }
      }
    }
    assert.deepEqual(missingRefs, [], `Missing i18n keys referenced in QML/JS:\n${missingRefs.join('\n')}`);
  });

  it('enforces Text.PlainText on all QML Text elements and Style.duration() on all NumberAnimations', () => {
    const qmlFiles = walkFiles(PLUGIN_DIR, (p) => p.endsWith('.qml'));
    const missingPlainText = [];
    const bareDurations = [];

    for (const file of qmlFiles) {
      const src = fs.readFileSync(file, 'utf8');
      const rel = path.relative(REPO_ROOT, file);

      const textRegex = /\bText\s*\{/g;
      let match;
      while ((match = textRegex.exec(src)) !== null) {
        const braceIdx = src.indexOf('{', match.index);
        const block = extractBraceBlock(src, braceIdx);
        if (!block.includes('Text.PlainText')) {
          const line = src.slice(0, match.index).split('\n').length;
          missingPlainText.push(`${rel}:${line}`);
        }
      }

      const animRegex = /\bNumberAnimation(?:\s+on\s+[A-Za-z_][\w.]*)?\s*\{/g;
      while ((match = animRegex.exec(src)) !== null) {
        const braceIdx = src.indexOf('{', match.index);
        const block = extractBraceBlock(src, braceIdx);
        const durMatch = /\bduration\s*:\s*([^;\n}]+)/.exec(block);
        if (durMatch && !durMatch[1].includes('Style.duration(')) {
          const line = src.slice(0, match.index).split('\n').length;
          bareDurations.push(`${rel}:${line} -> duration: ${durMatch[1].trim()}`);
        }
      }
    }

    assert.deepEqual(
      missingPlainText,
      [],
      `Every QML Text block must set textFormat: Text.PlainText:\n${missingPlainText.join('\n')}`
    );
    assert.deepEqual(
      bareDurations,
      [],
      `Every QML NumberAnimation duration must use Style.duration():\n${bareDurations.join('\n')}`
    );
  });

  it('keeps every qs.Ui Button reachable by keyboard (focusable defaults to false upstream)', () => {
    const qmlFiles = walkFiles(PLUGIN_DIR, (p) => p.endsWith('.qml'));
    const unfocusable = [];
    for (const file of qmlFiles) {
      const src = fs.readFileSync(file, 'utf8');
      const rel = path.relative(REPO_ROOT, file);
      const buttonRegex = /(?<![\w.])Button\s*\{/g;
      let match;
      while ((match = buttonRegex.exec(src)) !== null) {
        const block = extractBraceBlock(src, src.indexOf('{', match.index));
        if (!/\bfocusable\s*:\s*true\b/.test(block)) {
          unfocusable.push(`${rel}:${src.slice(0, match.index).split('\n').length}`);
        }
      }
    }
    assert.deepEqual(unfocusable, [], `Every Button needs focusable: true:\n${unfocusable.join('\n')}`);
  });
});

describe('scripts/dev-sync.sh developer synchronization', () => {
  const scriptPath = path.join(REPO_ROOT, 'scripts', 'dev-sync.sh');

  function withIsolatedEnv(fn) {
    const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'island-dev-sync-'));
    const configDir = path.join(tmp, 'config');
    const binDir = path.join(tmp, 'bin');
    fs.mkdirSync(binDir, { recursive: true });

    for (const cmd of ['omarchy', 'omarchy-shell']) {
      const mockPath = path.join(binDir, cmd);
      fs.writeFileSync(mockPath, '#!/usr/bin/env bash\nprintf "%s %s\\n" "' + cmd + '" "$*" >> "$HOME/commands"\n');
      fs.chmodSync(mockPath, 0o755);
    }

    const runSync = (...args) =>
      spawnSync(scriptPath, args, {
        cwd: REPO_ROOT,
        env: {
          ...process.env,
          HOME: tmp,
          XDG_CONFIG_HOME: configDir,
          PATH: `${binDir}:${process.env.PATH || ''}`,
        },
        encoding: 'utf8',
        timeout: 15000,
      });

    try {
      fn({ tmp, configDir, runSync });
    } finally {
      fs.rmSync(tmp, { recursive: true, force: true });
    }
  }

  it('passes bash syntax validation', () => {
    const check = spawnSync('bash', ['-n', scriptPath], { encoding: 'utf8' });
    assert.equal(check.status, 0, check.stderr);
  });

  it('copies shell-plugin cleanly without symlinks and removes stale files', () => {
    withIsolatedEnv(({ tmp, configDir, runSync }) => {
      const dest = path.join(configDir, 'omarchy', 'plugins', PLUGIN_ID);
      const stale = path.join(dest, 'obsolete.qml');
      fs.mkdirSync(dest, { recursive: true });
      fs.writeFileSync(stale, 'stale');

      const res = runSync();
      assert.equal(res.status, 0, res.stderr);
      assert.equal(fs.existsSync(stale), false);
      assert.equal(fs.statSync(path.join(dest, 'manifest.json')).isFile(), true);
      assert.equal(fs.statSync(path.join(dest, 'shell-plugin', 'Island.qml')).isFile(), true);
      assert.equal(fs.statSync(path.join(dest, 'shell-plugin', 'HostIntegration.qml')).isFile(), true);

      const symlinks = walkFiles(dest).filter((p) => fs.lstatSync(p).isSymbolicLink());
      assert.deepEqual(symlinks, []);

      const commands = fs.readFileSync(path.join(tmp, 'commands'), 'utf8');
      assert.match(commands, /omarchy plugin validate/);
      assert.match(commands, /omarchy restart shell/);
    });
  });

  it('protects git-managed installs unless --force is passed', () => {
    withIsolatedEnv(({ configDir, runSync }) => {
      const dest = path.join(configDir, 'omarchy', 'plugins', PLUGIN_ID);
      const gitHead = path.join(dest, '.git', 'HEAD');
      fs.mkdirSync(path.dirname(gitHead), { recursive: true });
      fs.writeFileSync(gitHead, 'ref: refs/heads/main\n');

      const blocked = runSync();
      assert.notEqual(blocked.status, 0);
      assert.match(blocked.stderr, /omarchy plugin update/);
      assert.equal(fs.readFileSync(gitHead, 'utf8'), 'ref: refs/heads/main\n');

      const forced = runSync('--force');
      assert.equal(forced.status, 0, forced.stderr);
      assert.equal(fs.existsSync(gitHead), true);
      assert.equal(fs.statSync(path.join(dest, 'manifest.json')).isFile(), true);
      assert.equal(fs.statSync(path.join(dest, 'shell-plugin', 'Island.qml')).isFile(), true);
    });
  });
});
