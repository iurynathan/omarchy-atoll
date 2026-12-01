'use strict';

const assert = require('node:assert/strict');
const { describe, it } = require('node:test');
const { loadQmlJs } = require('../helpers/load_qml_js');

const agenda = loadQmlJs('AgendaModel.js');
const ical = loadQmlJs('IcalModel.js');
const service = loadQmlJs('ServiceModel.js');

describe('AgendaModel grouping, countdown, deduplication, and due events', () => {
  const day = new Date(2026, 10, 16);
  const now = new Date(2026, 10, 16, 10);
  const ms = now.getTime();
  const past = { id: 'past', start: ms - 7200000, end: ms - 3600000 };
  const next = { id: 'next', start: ms + 600000, end: ms + 4200000 };
  const allDay = { id: 'day', allDay: true, start: +day, end: +new Date(2026, 10, 17) };

  it('filters day boundaries, groups upcoming events, and computes countdowns & year progress', () => {
    assert.equal(agenda.onDay(allDay, +day), true);
    assert.equal(agenda.onDay(allDay, +new Date(2026, 10, 17)), false);
    assert.equal(agenda.onDay({ start: +day, end: +day }, +day), true);
    assert.equal(agenda.onDay({ start: +day, end: +day }, +new Date(2026, 10, 15)), false);
    assert.equal(agenda.groups([past, next, allDay], 0, now).reduce((n, g) => n + g.events.length, 0), 2);
    assert.equal(agenda.groups([past, next], +day, now)[0].events.length, 2);
    assert.equal(agenda.next([past, allDay, next], now, {}).id, 'next');
    assert.equal(agenda.next([next], now, { next: true }), null);
    assert.equal(agenda.countdown(next, now).minutes, 10);
    assert.equal(agenda.countdown(past, now).ongoing, true);
    assert.equal(agenda.yearProgress(new Date(2024, 0, 1)), 0);
    const midYear = agenda.yearProgress(new Date(2024, 6, 2));
    assert.ok(midYear > 0.49 && midYear < 0.51);
  });

  it('combines shared multi-source events and evaluates dueEvent eligibility', () => {
    const a = { ...next, uid: 'same', reminderId: 'same/1', sourceId: 'a', sourceName: 'A', title: 'Review' };
    const b = { ...a, id: 'other', sourceId: 'b', sourceName: 'B' };
    assert.equal(agenda.combine([a, b]).length, 1);
    assert.equal(agenda.combine([a, b])[0].origins.length, 2);
    assert.equal(agenda.combine([a, { ...b, title: 'Different' }]).length, 2);

    assert.equal(agenda.dueEvent([next], now, 10, {}).id, 'next');
    assert.equal(agenda.dueEvent([next], now, 9, {}), null);
    assert.equal(agenda.dueEvent([{ ...next, stale: true }], now, 10, {}), null);
    assert.equal(agenda.dueEvent([{ ...next, reminders: false }], now, 10, {}), null);
    assert.equal(agenda.dueEvent([{ ...next, reminderId: 'shared' }], now, 10, { shared: true }), null);
    assert.equal(agenda.dueEvent([allDay], now, 10, {}), null);
  });
});

describe('IcalModel parsing, recurrence, timezones, and link extraction', () => {
  function singleEvent(extra) {
    return ical.parse(
      `BEGIN:VCALENDAR\nBEGIN:VEVENT\nUID:test\nSUMMARY:Meeting\nDTSTART:20261116T100000Z\n${extra}\nEND:VEVENT\nEND:VCALENDAR`
    )[0];
  }

  function cal(body) {
    return `BEGIN:VCALENDAR\r\n${body}\r\nEND:VCALENDAR`;
  }

  function vevent(body) {
    return `BEGIN:VEVENT\r\n${body}\r\nEND:VEVENT`;
  }

  it('extracts meeting/event URLs safely and bounds oversized descriptions', () => {
    assert.equal(
      ical.meetingLink(singleEvent('DESCRIPTION:Join https://meet.google.com/abc-defg-hij')),
      'https://meet.google.com/abc-defg-hij'
    );
    assert.equal(
      ical.meetingLink(singleEvent('LOCATION:https://company.zoom.us/j/123456?pwd=example')),
      'https://company.zoom.us/j/123456?pwd=example'
    );
    assert.equal(ical.meetingLink(singleEvent('DESCRIPTION:https://meet.google.com.evil.invalid/abc')), '');
    assert.equal(ical.meetingLink(singleEvent('DESCRIPTION:javascript:alert(1)')), '');
    assert.equal(ical.eventLink(singleEvent('URL:javascript:alert(1)')), '');
    assert.equal(
      ical.eventLink(singleEvent('URL:https://calendar.google.com/calendar/event?eid=example')),
      'https://calendar.google.com/calendar/event?eid=example'
    );

    const instantaneous = singleEvent('DESCRIPTION:A\\n<img src="https://example.invalid">');
    const parsed = ical.candidates([instantaneous], Date.UTC(2026, 10, 16), Date.UTC(2026, 10, 17)).events[0];
    assert.equal(parsed.start.wall, parsed.end.wall);
    assert.equal(parsed.description.text, 'A\n<img src="https://example.invalid">');
    assert.equal(ical.description('x'.repeat(20001)).truncated, true);
    assert.equal(ical.description('x'.repeat(20001)).text.length, 20000);
  });

  it('handles durations, multi-week events, RRULEs, EXDATE, RECURRENCE-ID, and TZID resolution', () => {
    const issueFor = (extra) =>
      Array.from(ical.candidates([singleEvent(extra)], Date.UTC(2026, 10, 16), Date.UTC(2026, 10, 17)).issues);

    assert.deepEqual(issueFor('DTEND:20261116T090000Z'), ['endBeforeStart']);
    assert.deepEqual(issueFor('DURATION:P32D'), []);
    assert.deepEqual(issueFor('DURATION:P999999W'), ['durationLimit']);
    assert.deepEqual(issueFor('DURATION:invalid'), ['invalidDuration']);
    assert.deepEqual(issueFor('RRULE:FREQ=MONTHLY;BYDAY=MO;BYSETPOS=-1'), ['rule:BYSETPOS']);
    assert.deepEqual(issueFor('RRULE:FREQ=HOURLY'), ['frequency:HOURLY']);
    assert.deepEqual(issueFor('RRULE:FREQ=DAILY;X-UNKNOWN=PRIVATE'), ['rule:OTHER']);
    assert.deepEqual(issueFor('RRULE:FREQ=DAILY;COUNT=3'), []);

    const windowStart = Date.UTC(2026, 11, 20);
    const windowEnd = Date.UTC(2026, 11, 27);
    const holidayItems = ical.candidates([singleEvent('DTEND:20270115T100000Z')], windowStart, windowEnd);
    assert.equal(ical.materialize(holidayItems.events, {}, windowStart, windowEnd).length, 1);
    const longWeeks = ical.candidates([singleEvent('DURATION:P9W')], windowStart, windowEnd);
    assert.equal(ical.materialize(longWeeks.events, {}, windowStart, windowEnd).length, 1);

    const wall = singleEvent('DTEND;TZID=America/Maceio:20261116T083000');
    const wallItems = ical.candidates([wall], Date.UTC(2026, 10, 16), Date.UTC(2026, 10, 17));
    const zones = { [ical.dateKey(wallItems.events[0].end)]: Date.UTC(2026, 10, 16, 11, 30) };
    assert.equal(
      ical.materialize(wallItems.events, zones, Date.UTC(2026, 10, 16), Date.UTC(2026, 10, 17))[0].end,
      Date.UTC(2026, 10, 16, 11, 30)
    );

    const base = 'UID:test\r\nSUMMARY:Standup\r\nDTSTART:20261116T140000Z\r\nDTEND:20261116T150000Z';
    const start = Date.UTC(2026, 10, 16);
    const end = Date.UTC(2026, 11, 1);
    const baseCandidates = ical.candidates(ical.parse(cal(vevent(base))), start, end);
    assert.equal(baseCandidates.events.length, 1);
    assert.equal(ical.materialize(baseCandidates.events, {}, start, end)[0].start, Date.UTC(2026, 10, 16, 14));
    assert.equal(ical.candidates(ical.parse(cal(vevent(`${base}\r\nRRULE:FREQ=DAILY;COUNT=3`))), start, end).events.length, 3);
    assert.equal(ical.candidates(ical.parse(cal(vevent(`${base}\r\nRRULE:FREQ=WEEKLY;COUNT=3;BYDAY=MO`))), start, end).events.length, 3);
    assert.equal(
      ical.candidates(ical.parse(cal(vevent(`${base}\r\nRRULE:FREQ=DAILY;COUNT=3\r\nEXDATE:20261117T140000Z`))), start, end).events.length,
      2
    );
    assert.equal(ical.candidates(ical.parse(cal(vevent(`${base}\r\nRRULE:FREQ=WEEKLY;BYSETPOS=1`))), start, end).warnings, 1);
    assert.equal(ical.candidates(ical.parse(cal(vevent(`${base}\r\nSTATUS:CANCELLED`))), start, end).events.length, 0);
    assert.equal(
      ical.candidates(
        ical.parse(
          cal(`${vevent(`${base}\r\nRRULE:FREQ=DAILY;COUNT=3`)}\r\n${vevent('UID:test\r\nRECURRENCE-ID:20261117T140000Z\r\nSTATUS:CANCELLED')}`)
        ),
        start,
        end
      ).events.length,
      2
    );

    assert.equal(ical.stamp('20260230T120000Z', {}), null);
    assert.equal(ical.stamp('20261116T090000', { TZID: '../../etc/passwd' }), null);
    assert.throws(() => ical.parse('not a calendar'));
    assert.throws(() => ical.parse('BEGIN:VCALENDAR'));

    const tz = ical.candidates(
      ical.parse(cal(vevent('UID:tz\r\nSUMMARY:Local\r\nDTSTART;TZID=America/Maceio:20261116T090000\r\nDTEND;TZID=America/Maceio:20261116T100000'))),
      start,
      end
    ).events;
    assert.equal(ical.unresolved(tz, {}).length, 2);
    const resolved = {
      [ical.dateKey(tz[0].start)]: Date.UTC(2026, 10, 16, 12),
      [ical.dateKey(tz[0].end)]: Date.UTC(2026, 10, 16, 13),
    };
    assert.equal(ical.materialize(tz, resolved, start, end)[0].start, Date.UTC(2026, 10, 16, 12));

    assert.equal(ical.ruleMatches({ FREQ: 'MONTHLY', BYDAY: '3MO' }, Date.UTC(2026, 9, 19, 14), Date.UTC(2026, 10, 16, 14)), true);
    assert.equal(ical.ruleMatches({ FREQ: 'MONTHLY', BYDAY: '-1MO' }, Date.UTC(2026, 9, 26, 14), Date.UTC(2026, 10, 30, 14)), true);
    assert.equal(ical.ruleMatches({ FREQ: 'YEARLY', BYDAY: '20MO' }, Date.UTC(2026, 4, 18), Date.UTC(2027, 4, 17)), true);
    assert.equal(ical.ruleMatches({ FREQ: 'YEARLY', BYDAY: '-1MO' }, Date.UTC(2026, 11, 28), Date.UTC(2027, 10, 29)), false);
    assert.equal(ical.ruleMatches({ FREQ: 'YEARLY', BYDAY: '-1MO' }, Date.UTC(2026, 11, 28, 12), Date.UTC(2027, 11, 27, 12)), true);
    assert.equal(ical.ruleMatches({ FREQ: 'YEARLY', BYMONTH: '5', BYDAY: '2MO' }, Date.UTC(2026, 4, 11), Date.UTC(2027, 4, 10)), true);

    const cutoff = ical.candidates(
      ical.parse(
        cal(
          vevent(
            'UID:limit\r\nSUMMARY:Boundary\r\nDTSTART;TZID=America/Maceio:20261116T090000\r\nDTEND;TZID=America/Maceio:20261116T100000\r\nRRULE:FREQ=DAILY;UNTIL=20261116T110000Z\r\nRDATE;TZID=America/Maceio:20261117T090000'
          )
        )
      ),
      start,
      end
    ).events;
    const offsets = {};
    ical.unresolved(cutoff, {}).forEach((st) => {
      offsets[ical.dateKey(st)] = st.wall + 3 * 3600000;
    });
    assert.equal(ical.materialize(cutoff, offsets, start, end).length, 1);
    assert.equal(ical.materialize(cutoff, offsets, start, end)[0].start, Date.UTC(2026, 10, 17, 12));
  });
});

describe('ServiceModel URL normalization, notifications, EQ levels, and hydration schedule', () => {
  it('validates iCal URLs, notification sanitization, CAVA levels, and next water reminder time', () => {
    assert.equal(service.icalUrl('webcal://example.invalid/private.ics'), 'https://example.invalid/private.ics');
    assert.equal(service.icalUrl('http://example.invalid/a'), null);
    assert.equal(service.icalUrl('https://example.invalid/a\nBAD'), null);

    assert.equal(service.notification('Spotify', 'track', 'body', 'Spotify', true), null);
    assert.equal(service.notification('linux-island', 'own', 'body', '', true), null);
    assert.equal(service.notification('App', '<b>Hello</b>', '<img src="https://example.invalid">world', '', true).title, 'Hello');
    assert.equal(service.notification('App', 'Hi', 'private', '', false).body, '');

    assert.equal(service.levels('100;50;0;20;30;')[1], 0.5);
    assert.equal(service.levels('NaN;50;0;0;0;'), null);
    assert.equal(service.levels('101;50;0;0;0;'), null);

    const now = new Date(2026, 10, 16, 10);
    const day = new Date(2026, 10, 16).getTime() / 1000;
    assert.equal(service.nextWater(now, { consumed: 0, anchor: day + 9 * 3600 }, { water_enabled: false }, 0), null);
    assert.equal(service.nextWater(now, { consumed: 2000, anchor: day }, {}, 0), null);
    assert.equal(service.nextWater(now, { consumed: 0, anchor: day + 9 * 3600 }, {}, 0), day + 10 * 3600);
    assert.equal(
      service.nextWater(now, { consumed: 0, anchor: day + 9 * 3600, snooze_until: day + 11 * 3600 }, {}, 0),
      day + 11 * 3600
    );
    assert.equal(service.nextWater(new Date(2026, 10, 16, 23), { consumed: 0, anchor: day }, {}, 0), null);
    assert.equal(service.nextWater(new Date(2026, 10, 16, 7), { consumed: 0, anchor: day }, {}, 0), null);
  });
});
