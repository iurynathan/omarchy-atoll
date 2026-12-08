'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { describe, it } = require('node:test');
const { loadQmlJs, REPO_ROOT } = require('../helpers/load_qml_js');

const changelog = loadQmlJs('Changelog.js');
const manifest = JSON.parse(fs.readFileSync(path.join(REPO_ROOT, 'manifest.json'), 'utf8'));
const markdown = fs.readFileSync(path.join(REPO_ROOT, 'CHANGELOG.md'), 'utf8');

describe('Changelog shown in Settings and CHANGELOG.md', () => {
  it('starts at the manifest version and lists the same releases as CHANGELOG.md', () => {
    const versions = Array.from(changelog.releases, (release) => release.version);
    assert.equal(versions[0], manifest.version);
    const headings = [...markdown.matchAll(/^## (\d+\.\d+\.\d+) · (\d{4}-\d{2}-\d{2})$/gm)];
    assert.deepEqual(headings.map((match) => match[1]), versions);
    assert.deepEqual(headings.map((match) => match[2]), Array.from(changelog.releases, (release) => release.date));
  });

  it('has the same items in English, Portuguese and Spanish, and the English text matches CHANGELOG.md', () => {
    for (const release of changelog.releases) {
      const { en, pt, es } = release.items;
      assert.ok(en.length > 0, release.version);
      assert.equal(pt.length, en.length, `${release.version} pt`);
      assert.equal(es.length, en.length, `${release.version} es`);
      for (const item of [...en, ...pt, ...es]) assert.ok(item.trim().length > 0, release.version);
    }
    // Os itens de cada seção do Markdown, sem o link do PR, são os mesmos do plugin.
    const sections = markdown.split(/^## /m).slice(1);
    assert.equal(sections.length, changelog.releases.length);
    sections.forEach((section, index) => {
      const release = changelog.releases[index];
      const items = [...section.matchAll(/^- (.+)$/gm)].map((match) => match[1].replace(/ \(\[#\d+\]\([^)]*\)\)$/, ''));
      assert.deepEqual(items, Array.from(release.items.en), release.version);
    });
  });

  it('returns the latest releases in the requested language, with English as the fallback', () => {
    const [latest] = changelog.entries('pt', 1);
    assert.equal(latest.version, manifest.version);
    assert.equal(latest.items, changelog.releases[0].items.pt);
    assert.equal(changelog.entries('fr', 1)[0].items, changelog.releases[0].items.en);
    assert.equal(changelog.entries('en', 3).length, 3);
  });
});
