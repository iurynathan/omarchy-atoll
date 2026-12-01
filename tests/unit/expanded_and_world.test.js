'use strict';

const assert = require('node:assert/strict');
const { describe, it } = require('node:test');
const { loadQmlJs } = require('../helpers/load_qml_js');

const m = loadQmlJs('ExpandedModel.js');

describe('ExpandedModel hydration, calendar, Home cards, and World Time Travel', () => {
  const now = new Date(2026, 10, 16, 14, 0);

  it('tracks daily water state, clamped drink adjustments, and quick amount presets', () => {
    assert.equal(m.localDay(now), '2026-11-16');
    assert.equal(m.waterState({ date: '2026-11-15', consumed: 250 }, now).consumed, 0);
    assert.equal(m.waterState({ date: '2026-11-16', consumed: -5 }, now).consumed, 0);
    assert.equal(m.waterState({ date: '2026-11-16', consumed: 250, anchor: 'bad' }, now).consumed, 0);

    const state = m.drink(null, 250, now);
    assert.equal(state.consumed, 250);
    assert.equal(state.last_drink, now.getTime() / 1000);
    assert.equal(m.drink(state, -250, now).consumed, 0);
    assert.equal(m.drink(state, -1000, now).consumed, 0);

    // Desfazer tira a última dose de verdade, não um copo fixo.
    const two = m.drink(m.drink(null, 250, now), 500, now);
    assert.deepEqual(Array.from(two.doses), [250, 500]);
    assert.equal(m.lastDose(two, 250, now), 500);
    const undone = m.undoDrink(two, 250, now);
    assert.equal(undone.consumed, 250);
    assert.deepEqual(Array.from(undone.doses), [250]);
    assert.equal(m.undoDrink(undone, 250, now).consumed, 0);
    // Arquivo antigo, sem doses: cai no copo, sem passar do consumido.
    assert.equal(m.lastDose({ date: '2026-11-16', consumed: 100 }, 250, now), 100);
    assert.equal(m.undoDrink({ date: '2026-11-16', consumed: 600 }, 250, now).consumed, 350);
    // Lista adulterada é descartada sem zerar o consumo.
    const tampered = m.waterState({ date: '2026-11-16', consumed: 300, doses: [300, 'x'] }, now);
    assert.equal(tampered.consumed, 300);
    assert.deepEqual(Array.from(tampered.doses), []);
    assert.equal(m.drink(null, -250, now).doses.length, 0);

    assert.deepEqual(Array.from(m.waterQuickAmounts(250)), [150, 500]);
    assert.deepEqual(Array.from(m.waterQuickAmounts(500)), [150, 350]);
  });

  it('parses world cities safely and calculates shifted timezones and relative offsets', () => {
    assert.equal(m.cities('London|Europe/London, <b>City</b>|America/Maceio').length, 2);
    assert.equal(m.cities('x|../../etc/passwd, x|/etc/passwd, x|TZ=bad').length, 0);
    assert.equal(m.cities('London|Europe/London')[0].zone, 'Europe/London');
    assert.equal(m.cities([{ name: 'Tokyo, office', zone: 'Asia/Tokyo' }])[0].name, 'Tokyo, office');

    assert.equal(m.parseZoneOffset('+0100'), 60);
    assert.equal(m.parseZoneOffset('-0300'), -180);
    assert.equal(m.parseZoneOffset('+0545'), 345);
    assert.equal(m.parseZoneOffset('bad'), null);

    assert.equal(m.formatRelativeOffset(0, 'Same time'), 'Same time');
    assert.equal(m.formatRelativeOffset(180, 'Same time'), '+3h');
    assert.equal(m.formatRelativeOffset(-270, 'Same time'), '-4h30');

    const utcSample = Date.UTC(2026, 10, 17, 15, 0);
    const london = m.shiftedZoneParts(utcSample, 0, true, 'AM', 'PM');
    assert.equal(london.time, '15:00');
    assert.equal(london.daytime, true);

    const tokyoNight = m.shiftedZoneParts(utcSample, 540, false, 'AM', 'PM');
    assert.equal(tokyoNight.time, '12:00 AM');
    assert.equal(tokyoNight.day, 18);
    assert.equal(tokyoNight.daytime, false);

    assert.equal(m.formatTimeShift(0, 'Now'), 'Now');
    assert.equal(m.formatTimeShift(150, 'Now'), '+2h 30m');
    assert.equal(m.formatTimeShift(-120, 'Now'), '-2h');
  });

  it('orders Home sections, selects nextHomeEvent, and updates Home visibility preferences', () => {
    assert.equal(m.calendar(2024, 1, 1).filter((x) => x > 0).length, 29);
    assert.equal(m.calendar(2026, 10, 0)[0], 1);
    assert.equal(m.calendar(2026, 10, 1)[6], 1);

    assert.deepEqual(Array.from(m.homeOrder(['calendar', 'bad', 'calendar'])), [
      'calendar',
      'weather',
      'media',
      'upnext',
      'focus',
      'quiet',
      'world',
    ]);
    assert.deepEqual(Array.from(m.homeOrder(null)), [
      'weather',
      'media',
      'upnext',
      'focus',
      'quiet',
      'calendar',
      'world',
    ]);

    const nextPick = m.nextHomeEvent(
      [
        { id: 'past', start: now.getTime() - 7200000, end: now.getTime() - 3600000 },
        { id: 'later', start: now.getTime() + 7200000, end: now.getTime() + 9000000 },
        { id: 'soon', start: now.getTime() + 1200000, end: now.getTime() + 3000000 },
      ],
      now.getTime()
    );
    assert.equal(nextPick.event.id, 'soon');
    assert.equal(nextPick.todayCount, 2);

    // Dia inteiro e evento longo não escondem a reunião que começa em 10 min.
    const day0 = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
    const busy = m.nextHomeEvent(
      [
        { id: 'holiday', allDay: true, start: day0, end: day0 + 86400000 },
        { id: 'workshop', start: now.getTime() - 3600000, end: now.getTime() + 7200000 },
        { id: 'standup', start: now.getTime() + 600000, end: now.getTime() + 1500000 },
      ],
      now.getTime()
    );
    assert.equal(busy.event.id, 'standup');
    assert.equal(busy.todayCount, 3);

    const prefs = new Map();
    const store = {
      value: (key, fallback) => prefs.get(key) ?? fallback,
      set: (key, value) => prefs.set(key, value),
    };
    m.setHomeVisibility(store, 'world', false);
    assert.equal(prefs.get('world_clock_mode'), 'page');
    m.setHomeVisibility(store, 'world', true);
    assert.equal(prefs.get('world_clock_mode'), 'both');
    prefs.set('world_clock_mode', 'off');
    m.setHomeVisibility(store, 'world', true);
    assert.equal(prefs.get('world_clock_mode'), 'home');
    // Sem escolha salva, os relógios ficam só na aba Mundo.
    assert.equal(m.showsOnHome({ value: (key, fallback) => fallback }, 'world'), false);

    // O que importa agora sobe; o resto mantém a ordem salva.
    const saved = m.homeOrder(null);
    assert.deepEqual(Array.from(m.contextualHomeOrder(saved, {})), Array.from(saved));
    assert.deepEqual(Array.from(m.contextualHomeOrder(saved, { meetingSoon: true, focusing: true }).slice(0, 3)), ['upnext', 'focus', 'weather']);
    assert.equal(m.contextualHomeOrder(saved, { focusing: true }).length, saved.length);
    const nowMs = now.getTime();
    assert.equal(m.meetingSoon({ start: nowMs + 30 * 60000, end: nowMs + 60 * 60000 }, nowMs), true);
    assert.equal(m.meetingSoon({ start: nowMs + 31 * 60000, end: nowMs + 60 * 60000 }, nowMs), false);
    assert.equal(m.meetingSoon({ start: nowMs - 60000, end: nowMs + 60000 }, nowMs), true);
    assert.equal(m.meetingSoon({ start: nowMs - 120000, end: nowMs - 60000 }, nowMs), false);
    assert.equal(m.meetingSoon({ start: nowMs, end: nowMs + 60000, allDay: true }, nowMs), false);
    assert.equal(m.meetingSoon(null, nowMs), false);

    // Semana corrente: segunda 16/11/2026 é o primeiro dia com início na segunda.
    const days = m.week(new Date(2026, 10, 19, 10, 0), 1);
    assert.equal(days.length, 7);
    assert.equal(days[0].getDate(), 16);
    assert.equal(days[0].getDay(), 1);
    assert.equal(m.week(new Date(2026, 10, 15), 1)[0].getDate(), 9);
    // Semana que atravessa o mês.
    const edge = m.week(new Date(2026, 11, 1), 0);
    assert.equal(edge[0].getMonth(), 10);
    assert.equal(edge[6].getMonth(), 11);

    m.setHomeVisibility(store, 'quiet', true);
    assert.equal(prefs.get('notif_dnd_home'), true);
    m.setHomeVisibility(store, 'weather', false);
    assert.equal(m.showsOnHome(store, 'weather'), false);
  });
});
