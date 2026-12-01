'use strict';

const assert = require('node:assert/strict');
const { describe, it } = require('node:test');
const { createSandbox, runQsTest } = require('../helpers/qs_harness');

function localDateIso(d = new Date()) {
  const y = d.getFullYear();
  const m = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${y}-${m}-${day}`;
}

describe('Alerts, sample previews, and hydration reminders runtime (Quickshell)', () => {
  it('handles due hydration reminders, desktop snooze action, audio volume, and DND suppression', () => {
    const sandbox = createSandbox({
      mocks: {
        'pw-play': 'printf "%s\\n" "$*" >> "$ISLAND_TEST_DIR/sounds"',
        'notify-send': 'printf "%s\\n" called >> "$ISLAND_TEST_DIR/notices"\nprintf "%s\\n" snooze',
      },
    });

    try {
      for (const quiet of [true, false]) {
        sandbox.removeFile('sounds');
        sandbox.removeFile('notices');
        sandbox.writeFile('config/linux-island/config.json', {
          agenda_enabled: false,
          notif_enabled: false,
          notif_dnd: quiet,
          peek_in_dnd: true,
          water_enabled: true,
          water_interval_min: 5,
          water_start_h: 0,
          water_end_h: 24,
          water_notify: true,
          water_sound: true,
          water_sound_volume: 42,
          water_snooze_min: 10,
          eq_reactive: false,
        });
        sandbox.writeFile('state/linux-island/water.json', {
          date: localDateIso(),
          consumed: 0,
          anchor: Math.floor(Date.now() / 1000) - 600,
          last_drink: null,
          snooze_until: null,
        });

        sandbox.runQml({
          qmlFile: 'reminders.qml',
          expectMarker: 'ISLAND_REMINDER_RUNTIME_OK',
          env: { ISLAND_QUIET: String(quiet) },
          timeoutMs: 12000,
        });

        if (quiet) {
          assert.equal(sandbox.exists('notices'), false, 'notify-send must not fire during DND');
          assert.equal(sandbox.exists('sounds'), false, 'pw-play must not fire during DND');
        } else {
          const notices = sandbox.readFile('notices').trim().split('\n');
          const sounds = sandbox.readFile('sounds').trim().split('\n');
          assert.equal(notices.length, 1);
          assert.equal(sounds.length, 1);
          assert.match(sounds[0], /--volume=0\.42/);
        }
      }
    } finally {
      sandbox.cleanup();
    }
  });

  it('previews alert/sound samples while disabled without mutating state, reports sound errors, and enforces timed/manual DND', async () => {
    await runQsTest({
      qmlFile: 'alert_samples.qml',
      expectMarker: 'ISLAND_ALERT_TESTS_OK',
      timeoutMs: 12000,
      files: {
        'config/linux-island/config.json': {
          agenda_enabled: false,
          water_enabled: false,
          notif_enabled: false,
          water_sound: false,
          agenda_sound: false,
          water_sound_volume: 42,
          eq_reactive: false,
          notif_duration_s: 2,
          language: 'en',
        },
      },
      mocks: {
        'pw-play': `#!/usr/bin/env bash
printf '%s\\n' "$*" >> "$ISLAND_TEST_DIR/sounds"
[[ "$*" != *"/bell.oga" ]]
`,
      },
      verify: (sandbox) => {
        const sounds = sandbox.readFile('sounds').trim().split('\n');
        assert.equal(sounds.length, 2);
        assert.match(sandbox.readFile('sounds'), /--volume=0\.42/);
        assert.equal(sandbox.exists('state/linux-island/water.json'), false, 'Sample alerts must not persist water.json');
      },
    });
  });
});
