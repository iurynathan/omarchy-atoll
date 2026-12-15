'use strict';

const assert = require('node:assert/strict');
const { describe, it } = require('node:test');
const { createSandbox, runQsTest } = require('../helpers/qs_harness');

describe('Settings editors, previews, weather cache, and Omarchy host integration runtime (Quickshell)', () => {
  it('validates ColorField HSV/hex input, RGBA opacity persistence, and cancel rollback', async () => {
    await runQsTest({
      qmlFile: 'colors.qml',
      expectMarker: 'ISLAND_COLORS_OK',
      timeoutMs: 10000,
    });
  });

  it('saves, bounds-checks, inherits, and resets per-piece styling in Inspector', async () => {
    await runQsTest({
      qmlFile: 'piece_editor.qml',
      expectMarker: 'ISLAND_PIECE_EDITOR_OK',
      timeoutMs: 10000,
    });
  });

  it('loads Alerts, Information, Look, Media and General with named keyboard toggles, honest water hours and a two-click reset', async () => {
    await runQsTest({
      qmlFile: 'settings_pages.qml',
      env: { ISLAND_VERSION: require('../../manifest.json').version },
      expectMarker: 'ISLAND_SETTINGS_PAGES_OK',
      timeoutMs: 12000,
    });
  });

  it('opens Settings from the pill payload without writing the read-only overlay screen', async () => {
    await runQsTest({
      qmlFile: 'settings_open.qml',
      expectMarker: 'ISLAND_SETTINGS_OPEN_OK',
      timeoutMs: 10000,
    });
  });

  it('renders PillDemo shared preview scenarios and hidden piece selection with zero config writes', async () => {
    await runQsTest({
      qmlFile: 'preview.qml',
      expectMarker: 'ISLAND_PREVIEW_OK',
      timeoutMs: 10000,
    });
  });

  it('saves, exports, protects existing files, imports, applies, and deletes layout profiles without leaking private fields', async () => {
    await runQsTest({
      qmlFile: 'layout_profiles.qml',
      expectMarker: 'ISLAND_PROFILES_OK',
      timeoutMs: 12000,
      files: {
        'invalid.json': {
          kind: 'atoll-layout',
          version: 2,
          profile: { name: 'Invalid' },
        },
      },
      verify: (sandbox) => {
        const raw = sandbox.readFile('layout.json');
        assert.equal(/PRIVATE|Personal place|notif_dnd/.test(raw), false, 'Exported profile leaked private preferences');
        const parsed = JSON.parse(raw);
        assert.equal(parsed.kind, 'atoll-layout');
        assert.equal(parsed.version, 1);
        assert.equal(parsed.profile.settings.bar_spacing, 12);
        for (const forbidden of ['city', 'agenda_sources', 'notif_dnd']) {
          assert.equal(forbidden in parsed.profile.settings, false);
        }
      },
    });
  });

  it('persists weather forecast cache offline while isolating city/unit changes and expiring past hours', () => {
    const sandbox = createSandbox();
    try {
      for (const mode of ['online', 'offline']) {
        sandbox.runQml({
          qmlFile: 'weather_cache.qml',
          expectMarker: 'ISLAND_WEATHER_OK',
          env: { ISLAND_WEATHER_CASE: mode },
          timeoutMs: 10000,
        });
      }
    } finally {
      sandbox.cleanup();
    }
  });

  it('simulates World times with the offset of the simulated instant, one date call per settled move', async () => {
    await runQsTest({
      qmlFile: 'world_clock.qml',
      expectMarker: 'ISLAND_WORLD_CLOCK_OK',
      timeoutMs: 10000,
      // Berlim troca de horário junto com Londres: o rótulo relativo fica -1h dos dois lados.
      env: { TZ: 'Europe/Berlin' },
      mocks: { date: 'printf "%s\\n" "$*" >> "$ISLAND_TEST_DIR/date.log"\nexec /usr/bin/date "$@"' },
      verify: (sandbox) => {
        const calls = sandbox.readFile('date.log').trim().split('\n');
        // London: now, after the change and before it; Kolkata: now and after; Tokyo: now only.
        assert.equal(calls.length, 6, calls.join('\n'));
        assert.equal(calls.filter((c) => c.startsWith('--date=@1774752')).length, 2, calls.join('\n'));
      },
    });
  });

  it('migrates legacy world clocks, previews live timezone offsets, renames, cancels, and persists JSON array', async () => {
    await runQsTest({
      qmlFile: 'world_editor.qml',
      expectMarker: 'ISLAND_WORLD_EDITOR_OK',
      timeoutMs: 15000,
      files: {
        'config/atoll/config.json': {
          world_cities: 'London|Europe/London',
        },
      },
      verify: (sandbox) => {
        const config = JSON.parse(sandbox.readFile('config/atoll/config.json'));
        assert.deepEqual(config.world_cities, [{ name: 'Tokyo office', zone: 'Asia/Tokyo' }]);
      },
    });
  });

  it('handles first-run Home onboarding, reversible General shortcut toggle, backups, and 1-click bar center takeover', async () => {
    await runQsTest({
      qmlFile: 'host_integration.qml',
      expectMarker: 'ISLAND_HOST_INTEGRATION_OK',
      timeoutMs: 14000,
      files: {
        'config/hypr/bindings.lua': '-- user line\n',
        'config/omarchy/shell.json': {
          bar: {
            layout: {
              center: [{ id: 'omarchy.clock' }],
              centerEnd: [{ id: 'omarchy.weather' }, { id: 'iurynathan.atoll' }],
            },
          },
        },
        'config/atoll/config.json': {
          agenda_enabled: false,
          water_enabled: false,
          notif_enabled: false,
          hover_expand: false,
          eq_reactive: false,
          language: 'en',
        },
      },
      mocks: {
        hyprctl: `#!/usr/bin/env bash
printf 'hyprctl %s\\n' "$*" >> "$ISLAND_TEST_DIR/commands"
`,
        omarchy: `#!/usr/bin/env bash
printf 'omarchy %s\\n' "$*" >> "$ISLAND_TEST_DIR/commands"
if [[ "$*" == *"bar move iurynathan.atoll"* ]]; then
  printf '%s\\n' '{"bar":{"layout":{"center":[{"id":"iurynathan.atoll"}],"centerEnd":[{"id":"omarchy.system-update"}]}}}' > "$XDG_CONFIG_HOME/omarchy/shell.json"
fi
`,
      },
      verify: (sandbox) => {
        assert.equal(sandbox.readFile('config/hypr/bindings.lua'), '-- user line\n');
        assert.equal(sandbox.exists('state/atoll/backups/bindings.lua.bak'), true);
        const commands = sandbox.readFile('commands');
        assert.match(commands, /hyprctl reload/);
        assert.match(commands, /hyprctl configerrors/);
        assert.match(commands, /omarchy bar move iurynathan\.atoll --section center --index 0/);
      },
    });
  });

  it('rolls back bindings.lua automatically if hyprctl configerrors reports an error after writing', async () => {
    await runQsTest({
      qmlFile: 'host_integration.qml',
      expectMarker: 'ISLAND_HOST_ROLLBACK_OK',
      timeoutMs: 14000,
      env: { ISLAND_TEST_HYPR_ROLLBACK: 'true' },
      files: {
        'config/hypr/bindings.lua': '-- user line\n',
        'config/omarchy/shell.json': {
          bar: {
            layout: {
              center: [{ id: 'omarchy.clock' }],
              centerEnd: [{ id: 'omarchy.weather' }, { id: 'iurynathan.atoll' }],
            },
          },
        },
        'config/atoll/config.json': {
          agenda_enabled: false,
          water_enabled: false,
          notif_enabled: false,
          hover_expand: false,
          eq_reactive: false,
          language: 'en',
        },
      },
      mocks: {
        hyprctl: `#!/usr/bin/env bash
printf 'hyprctl %s\\n' "$*" >> "$ISLAND_TEST_DIR/commands"
if [[ "\${1:-}" == "configerrors" ]]; then
  echo "simulated hyprland config error"
fi
`,
        omarchy: '#!/usr/bin/env bash\nexit 0\n',
      },
      verify: (sandbox) => {
        assert.equal(sandbox.readFile('config/hypr/bindings.lua'), '-- user line\n');
      },
    });
  });
});
