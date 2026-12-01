'use strict';

const { describe, it } = require('node:test');
const { runQsTest } = require('../helpers/qs_harness');

describe('Pill, meeting countdown, media state, and productivity UX runtime (Quickshell)', () => {
  it('bridges MPRIS metadata/cover/reconnect gaps without leaking art across players', async () => {
    await runQsTest({
      qmlFile: 'media_state.qml',
      expectMarker: 'ISLAND_MEDIA_RUNTIME_OK',
      timeoutMs: 10000,
    });
  });

  it('coordinates peer widgets, live bar foreground, meeting countdown, presentation mode, bar edges, and Home day click', async () => {
    await runQsTest({
      qmlFile: 'island_meeting.qml',
      expectMarker: 'ISLAND_MEETING_OK',
      timeoutMs: 12000,
      files: {
        'config/linux-island/config.json': {
          city: 'Example',
          hover_expand: false,
          language: 'en',
        },
      },
    });
  });

  it('executes 1-click pill quick actions via bar hit-targets, Focus timer, Home Up Next & DND buttons, water presets, smart context, and World Time Travel', async () => {
    await runQsTest({
      qmlFile: 'productivity.qml',
      expectMarker: 'ISLAND_PRODUCTIVITY_OK',
      timeoutMs: 14000,
      files: {
        'config/linux-island/config.json': {
          agenda_enabled: true,
          water_enabled: false,
          notif_enabled: false,
          hover_expand: false,
          eq_reactive: false,
          language: 'en',
          world_cities: 'London|Europe/London',
        },
      },
      mocks: {
        'pw-play': 'printf "%s\\n" "$*" >> "$ISLAND_TEST_DIR/sounds"',
      },
    });
  });
});
