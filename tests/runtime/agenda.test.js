'use strict';

const assert = require('node:assert/strict');
const { describe, it } = require('node:test');
const { runQsTest } = require('../helpers/qs_harness');

function formatWallInZone(date, timeZone) {
  const parts = Object.fromEntries(
    new Intl.DateTimeFormat('en-CA', {
      timeZone,
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
      hour: '2-digit',
      minute: '2-digit',
      second: '2-digit',
      hourCycle: 'h23',
    })
      .formatToParts(date)
      .map((p) => [p.type, p.value])
  );
  return `${parts.year}${parts.month}${parts.day}T${parts.hour}${parts.minute}${parts.second}`;
}

function pad2(n) {
  return String(n).padStart(2, '0');
}

describe('Agenda runtime (Quickshell)', () => {
  it('syncs private iCal feed via curl stdin, resolves TZID, keeps stale cache on error, retries on its own, and reconnects', async () => {
    const nowMs = Date.now();
    const startDate = new Date(nowMs + 3600 * 1000);
    const endDate = new Date(nowMs + 7200 * 1000);
    const startWall = formatWallInZone(startDate, 'America/Maceio');
    const endWall = formatWallInZone(endDate, 'America/Maceio');

    const nextMonthDate = new Date();
    nextMonthDate.setDate(1);
    nextMonthDate.setMonth(nextMonthDate.getMonth() + 1);
    nextMonthDate.setDate(17);
    const nextMonthStamp = `${nextMonthDate.getFullYear()}${pad2(nextMonthDate.getMonth() + 1)}${pad2(nextMonthDate.getDate())}`;

    const ics = [
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      'BEGIN:VEVENT',
      'UID:runtime-fixture',
      'SUMMARY:Runtime fixture',
      `DTSTART;TZID=America/Maceio:${startWall}`,
      `DTEND;TZID=America/Maceio:${endWall}`,
      'END:VEVENT',
      'BEGIN:VEVENT',
      'UID:next-month-fixture',
      'SUMMARY:Next month fixture',
      `DTSTART:${nextMonthStamp}T120000Z`,
      `DTEND:${nextMonthStamp}T130000Z`,
      'END:VEVENT',
      'END:VCALENDAR',
      '',
    ].join('\n');

    await runQsTest({
      qmlFile: 'agenda_feed.qml',
      expectMarker: 'ISLAND_AGENDA_RUNTIME_OK',
      timeoutMs: 20000,
      env: {
        ISLAND_TEST_EXPECTED: String(Math.floor(startDate.getTime() / 1000)),
      },
      files: {
        secret: 'https://example.invalid/calendar.ics\n',
        'calendar.ics': ics,
      },
      mocks: {
        'secret-tool': `
case "$1" in
  lookup) cat "$ISLAND_TEST_DIR/secret" ;;
  clear) rm -f "$ISLAND_TEST_DIR/secret" ;;
  store) cat > "$ISLAND_TEST_DIR/secret" ;;
  *) exit 2 ;;
esac
`,
        curl: `
for arg in "$@"; do [[ "$arg" != https:* ]] || exit 2; done
IFS= read -r input
[[ "$input" == 'url = "https://example.invalid/calendar.ics"' ]] || exit 3
echo >> "$ISLAND_TEST_DIR/curl-calls"
# The second and third downloads fail; the rest succeed.
calls=$(wc -l < "$ISLAND_TEST_DIR/curl-calls")
(( calls != 2 && calls != 3 )) || exit 22
cat "$ISLAND_TEST_DIR/calendar.ics"
`,
      },
      verify: (sandbox) => {
        // First sync, two failures, the retry that recovers, and the reconnect:
        // no extra downloads.
        assert.equal(sandbox.readFile('curl-calls').split('\n').length - 1, 5);
      },
    });
  });

  it('spaces out retries while every download fails, then waits for the regular cycle', async () => {
    await runQsTest({
      qmlFile: 'agenda_retry_backoff.qml',
      expectMarker: 'ISLAND_AGENDA_BACKOFF_OK',
      timeoutMs: 10000,
      files: { secret: 'https://example.invalid/revoked.ics\n' },
      mocks: {
        'secret-tool': `
case "$1" in
  lookup) cat "$ISLAND_TEST_DIR/secret" ;;
  *) exit 2 ;;
esac
`,
        curl: `
IFS= read -r input
date +%s%3N >> "$ISLAND_TEST_DIR/curl-calls"
exit 22
`,
      },
      verify: (sandbox) => {
        // The first download and four retries, nothing more, each wait about twice the last
        // (100, 200, 400 and 800 ms plus curl and timer overhead).
        const times = sandbox.readFile('curl-calls').trim().split('\n').map(Number);
        assert.equal(times.length, 5, times.join(' '));
        const gaps = times.slice(1).map((t, i) => t - times[i]);
        for (let i = 1; i < gaps.length; i++) assert.ok(gaps[i] > gaps[i - 1] * 1.5, `gaps ${gaps.join(', ')}`);
      },
    });
  });

  it('reads the keyring again when it fails at startup or a saved calendar is not found, but not for empty slots', async () => {
    const stamp = (date) => date.toISOString().replace(/[-:]/g, '').replace(/\.\d{3}/, '');
    const start = new Date(Date.now() + 3600 * 1000);
    const end = new Date(Date.now() + 7200 * 1000);
    const ics = ['BEGIN:VCALENDAR', 'VERSION:2.0', 'BEGIN:VEVENT', 'UID:keyring-fixture', 'SUMMARY:Keyring fixture',
      `DTSTART:${stamp(start)}`, `DTEND:${stamp(end)}`, 'END:VEVENT', 'END:VCALENDAR', ''].join('\n');
    await runQsTest({
      qmlFile: 'agenda_keyring_retry.qml',
      expectMarker: 'ISLAND_AGENDA_KEYRING_RETRY_OK',
      timeoutMs: 10000,
      files: {
        'calendar.ics': ics,
        'config/atoll/config.json': { agenda_sources: { 'ical-url': { name: 'NVGO' } } },
      },
      mocks: {
        'secret-tool': `
[[ "$1" == lookup ]] || exit 2
key="\${!#}"
echo >> "$ISLAND_TEST_DIR/lookup-$key"
calls=$(wc -l < "$ISLAND_TEST_DIR/lookup-$key")
case "$key" in
  locked) (( calls > 2 )) || { echo "secret-tool: Cannot create an item in a locked collection" >&2; exit 1; } ;;
  ical-url) (( calls > 2 )) || exit 1 ;;
  *) exit 1 ;;
esac
echo "https://example.invalid/$key.ics"
`,
        curl: `
IFS= read -r input
cat "$ISLAND_TEST_DIR/calendar.ics"
`,
      },
      verify: (sandbox) => {
        const calls = (key) => sandbox.readFile(`lookup-${key}`).split('\n').length - 1;
        assert.equal(calls('locked'), 3);
        assert.equal(calls('ical-url'), 3);
        for (let i = 2; i <= 10; i++) assert.equal(calls(`ical-url-${i}`), 1);
      },
    });
  });

  it('manages 10 multi-source slots, isolates broken feeds, deduplicates reminderIds, and never writes URLs to config.json', async () => {
    await runQsTest({
      qmlFile: 'agenda_sources.qml',
      expectMarker: 'ISLAND_SOURCES_OK',
      timeoutMs: 24000,
      files: {
        'ical-url': 'https://example.invalid/legacy\n',
      },
      mocks: {
        'secret-tool': `#!/usr/bin/env bash
[[ \${!#} =~ ^ical-url(-([2-9]|10))?$ ]] || exit 2
file="$ISLAND_TEST_DIR/\${!#}"
case "$1" in
  lookup) [[ -f "$file" ]] && cat "$file" ;;
  store) cat > "$file" ;;
  clear) rm -f "$file" ;;
esac
`,
        curl: `#!/usr/bin/env bash
for arg in "$@"; do [[ "$arg" != https:* ]] || exit 2; done
IFS= read -r url
[[ "$url" != *broken* ]] || exit 22
today="$(date +%Y%m%d)"
printf '%s\\n' BEGIN:VCALENDAR
for ((event=0; event<40; event++)); do
  printf '%s\\n' BEGIN:VEVENT "UID:shared-$event" "SUMMARY:Event $event" "DTSTART:\${today}T180000" "DTEND:\${today}T190000" 'DESCRIPTION:<img src="https://example.invalid/pixel">\\nPlain details' END:VEVENT
done
printf '%s\\n' END:VCALENDAR
`,
      },
      verify: (sandbox) => {
        const rawConfig = sandbox.readFile('config/atoll/config.json');
        assert.equal(rawConfig.includes('https:'), false, 'Private calendar URL leaked into config.json');
        const parsed = JSON.parse(rawConfig);
        assert.equal(parsed.agenda_sources['ical-url-2'].color, '#2288cc');
      },
    });
  });

  it('renders AgendaView with fixed calendar header, sanitized Qt rich text, sync disclosures, and scroll restoration', async () => {
    await runQsTest({
      qmlFile: 'agenda_view.qml',
      expectMarker: 'ISLAND_AGENDA_VIEW_OK',
      timeoutMs: 12000,
    });
  });

  it('shows the open-in-account toggle only for email accounts, the copy toggle only after it, and saves both on the source', async () => {
    await runQsTest({
      qmlFile: 'calendar_connection.qml',
      expectMarker: 'ISLAND_CALENDAR_CONNECTION_OK',
      timeoutMs: 12000,
    });
  });
});
