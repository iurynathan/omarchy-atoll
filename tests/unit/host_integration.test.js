'use strict';

const assert = require('node:assert/strict');
const { describe, it } = require('node:test');
const { loadQmlJs } = require('../helpers/load_qml_js');

const m = loadQmlJs('HostIntegrationModel.js');

describe('HostIntegrationModel Hyprland bindings.lua management and bar status', () => {
  it('detects active shortcuts, ignores Lua comments, and roundtrips managed block cleanly', () => {
    assert.equal(m.hasIslandShortcuts(''), false);
    assert.equal(
      m.hasIslandShortcuts('-- o.rebind("SUPER + CTRL + ALT + D", "Calendar", "omarchy-shell atoll toggle agenda")\n'),
      false
    );

    const base = '-- Keep personal overrides\no.bind("SUPER + CTRL + X", "Dictation", "omarchy-dictation toggle")\n';
    const enabled = m.updateBindingsLua(base, true);
    assert.equal(m.hasIslandShortcuts(enabled), true);
    assert.equal(m.updateBindingsLua(enabled, true), enabled);

    const disabled = m.updateBindingsLua(enabled, false);
    assert.equal(m.hasIslandShortcuts(disabled), false);
    assert.equal(disabled, base);

    assert.equal(m.updateBindingsLua('', true).includes('atoll toggle agenda'), true);

    // Shortcuts written before the rename are detected and replaced in place.
    const legacy = base + '-- omarchy-island: replace stock Calendar and World clock bar shortcuts.\n'
      + 'o.rebind("SUPER + CTRL + ALT + D", "Calendar", "omarchy-shell island toggle agenda")\n'
      + 'o.rebind("SUPER + CTRL + ALT + E", "World clock", "omarchy-shell island toggle world")\n';
    assert.equal(m.hasLegacyShortcuts(legacy), true);
    assert.equal(m.hasLegacyShortcuts(enabled), false);
    assert.equal(m.updateBindingsLua(legacy, true), enabled);
    assert.equal(m.updateBindingsLua(legacy, false), base);
    assert.equal(m.updateBindingsLua(m.updateBindingsLua('', true), false), '');
  });

  it('evaluates stock duplicate widgets and centered bar status from shell.json', () => {
    const stockShell = JSON.stringify({
      bar: {
        layout: {
          center: [{ id: 'omarchy.clock' }],
          centerEnd: [{ id: 'omarchy.weather' }, { id: 'iurynathan.atoll' }],
        },
      },
    });
    const stockStatus = m.barStatus(stockShell, '', 'iurynathan.atoll');
    assert.equal(stockStatus.hasDuplicates, true);
    assert.equal(stockStatus.islandInCenter, false);
    assert.equal(stockStatus.canCenterCleanly, true);

    const cleanShell = JSON.stringify({
      bar: {
        layout: {
          centerBegin: [{ id: 'omarchy.indicators' }],
          center: [{ id: 'iurynathan.atoll' }],
          centerEnd: [{ id: 'omarchy.system-update' }],
        },
      },
    });
    const cleanStatus = m.barStatus(cleanShell, stockShell, 'iurynathan.atoll');
    assert.equal(cleanStatus.hasDuplicates, false);
    assert.equal(cleanStatus.islandInCenter, true);
    assert.equal(cleanStatus.canCenterCleanly, false);
  });
});
