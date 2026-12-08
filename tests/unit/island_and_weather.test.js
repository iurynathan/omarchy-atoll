'use strict';

const assert = require('node:assert/strict');
const { describe, it } = require('node:test');
const { loadQmlJs } = require('../helpers/load_qml_js');

const model = loadQmlJs('IslandModel.js');
const locations = loadQmlJs('WeatherLocations.js');

describe('WeatherLocations geocoding, queries, and disambiguation', () => {
  it('filters invalid coordinates, builds disambiguated labels, and encodes search URLs', () => {
    const matches = locations.matches(
      {
        results: [
          { name: 'Springfield', admin1: 'Illinois', country: 'United States', latitude: 39.8, longitude: -89.6 },
          { name: 'Springfield', admin1: 'Massachusetts', country: 'United States', latitude: 42.1, longitude: -72.6 },
          { name: 'Invalid', latitude: 190, longitude: 0 },
        ],
      },
      6
    );
    assert.equal(matches.length, 2);
    assert.equal(locations.label(matches[1]), 'Springfield, Massachusetts, United States');
    assert.equal(locations.place(JSON.parse(JSON.stringify(matches[1]))).latitude, 42.1);
    assert.equal(locations.place('Aracaju'), null);
    assert.equal(locations.cleanName(' Aracaju '), 'Aracaju');
    assert.equal(locations.cityQuery('  São Paulo  '), 'São Paulo');
    assert.equal(locations.cityQuery('北京'), '北京');
    assert.equal(locations.cityQuery('9 de Julio'), '9 de Julio');
    assert.equal(locations.cityQuery('49030-250'), '');
    assert.equal(locations.cityQuery('-10.97, -37.07'), '');

    const previousPlace = locations.place({
      name: 'Aracaju',
      neighborhood: 'Farolândia',
      admin1: 'Sergipe',
      country: 'Brazil',
      latitude: -10.97,
      longitude: -37.07,
    });
    assert.equal(previousPlace.latitude, -10.97);
    assert.equal(locations.label(previousPlace), 'Aracaju, Sergipe, Brazil');
    assert.equal(
      locations.label(locations.place({ name: 'Berlin', admin1: 'Berlin', country: 'Germany', latitude: 52.5, longitude: 13.4 })),
      'Berlin, Germany'
    );
    assert.ok(locations.searchUrl('São Paulo, Brasil &x=1', 6, 'pt').endsWith('name=S%C3%A3o%20Paulo%2C%20Brasil%20%26x%3D1'));
  });
});

describe('IslandModel track time, visible layout, forecasts, and track peek policy', () => {
  it('formats track timestamps, ignores configured players, and trims orphan separators', () => {
    assert.equal(model.trackTime(83, 240, 'elapsed_total'), '1:23 / 4:00');
    assert.equal(model.trackTime(83, 240, 'remaining_total'), '-2:37 / 4:00');
    assert.equal(model.trackTime(300, 240, 'remaining'), '-0:00');
    assert.equal(model.trackTime(0, 0, 'off'), '');

    assert.equal(model.ignored({ identity: 'Chrome' }, ' spotify, Chrome '), true);
    assert.equal(model.ignored({ identity: 'Chrome' }, ''), false);

    const layout = [
      { id: 'separator', enabled: true, text: '|' },
      { id: 'clock', enabled: true },
      { id: 'separator', enabled: true, text: '·' },
      { id: 'title', enabled: true },
      { id: 'weather', enabled: true },
      { id: 'separator', enabled: true, text: '|' },
    ];
    assert.deepEqual(
      JSON.parse(JSON.stringify(model.visibleLayout(layout, { clock: true, weather: true }))).map((x) => x.id),
      ['clock', 'separator', 'weather']
    );
    assert.equal(model.visibleLayout([null, {}, { id: 'clock', enabled: true }, { id: 'clock', enabled: true }], { clock: true }).length, 1);
  });

  it('normalizes Open-Meteo forecasts and evaluates trackPreviewAllowed in DND', () => {
    assert.equal(model.location({ latitude: '1', longitude: 2 }), null);
    assert.equal(model.location({ latitude: 91, longitude: 0 }), null);
    assert.equal(model.forecast({ current: { temperature_2m: NaN, weather_code: 0 } }), null);

    const forecast = model.forecast({ current: { temperature_2m: 28.4, apparent_temperature: 30.7, weather_code: 3, is_day: 1 } });
    assert.equal(forecast.temperature, 28);
    assert.equal(forecast.feelsLike, 31);
    for (const apparent_temperature of [undefined, null, '29', Infinity, 250]) {
      assert.equal(model.forecast({ current: { temperature_2m: 27, apparent_temperature, weather_code: 0 } }).feelsLike, null);
    }
    assert.equal(model.forecast({ current: { temperature_2m: 75, apparent_temperature: 78.4, weather_code: 0 } }).feelsLike, 78);

    const hourlyForecast = model.forecast({
      current: { temperature_2m: 26.5, weather_code: 3, time: '2026-11-17T23:15' },
      hourly: {
        time: ['2026-11-17T23:00', '2026-11-18T00:00', '2026-11-18T01:00', 'bad'],
        temperature_2m: [27, 26.3, 25, 20],
        precipitation_probability: [0, 15, NaN, 20],
      },
    });
    assert.equal(hourlyForecast.time, '2026-11-17T23:15');
    assert.equal(hourlyForecast.hours.length, 2);
    assert.equal(hourlyForecast.hours[0].time, '2026-11-18T00:00');
    assert.equal(hourlyForecast.hours[0].rain, 15);
    assert.equal(hourlyForecast.hours[1].rain, null);
    assert.equal(model.forecast({ current: { temperature_2m: 28, weather_code: NaN } }), null);
    assert.equal(model.forecast({ current: { temperature_2m: 28, weather_code: 0 }, daily: { time: ['bad'] } }).days.length, 0);
    assert.equal(
      model.forecast({
        current: { temperature_2m: 28, weather_code: 0 },
        daily: { time: ['2026-11-16'], temperature_2m_max: [30], temperature_2m_min: [24], weather_code: [3], precipitation_probability_max: [50] },
      }).days[0].rain,
      50
    );

    assert.equal(model.trackPreviewAllowed({}, false), true);
    assert.equal(model.trackPreviewAllowed({}, true), false);
    assert.equal(model.trackPreviewAllowed({ peek_in_dnd: true }, true), true);
    assert.equal(model.trackPreviewAllowed({ peek_in_dnd: false }, true), false);
    assert.equal(model.trackPreviewAllowed({ peek_in_dnd: 'true' }, true), false);
    assert.equal(model.trackPreviewAllowed({ peek_on_track: false, peek_in_dnd: true }, true), false);
    assert.equal(model.trackPreviewAllowed({ peek_on_track: false, peek_in_dnd: true }, false), false);
    assert.equal(model.trackPreviewAllowed({ notif_enabled: false }, false), true);
    assert.equal(model.trackPreviewAllowed({ notif_enabled: false, peek_in_dnd: true }, true), true);
    assert.equal(model.trackPreviewAllowed({ peek_on_track: 'yes', peek_in_dnd: true }, true), false);
  });

  it('keeps an imminent or ongoing meeting ahead of app notifications in the pill', () => {
    const notification = { kind: 'notification', title: 'Chat' };
    const focusDone = { kind: 'focusDone', title: 'Focus done' };
    const water = { kind: 'water', title: 'Water' };
    const track = { kind: 'track', title: 'Song' };
    const focus = { kind: 'focus', title: 'Focus' };
    const meeting = (level) => ({ kind: 'meeting', level, actionKind: 'join' });

    // Reunião a até 5 min ou em andamento fica na frente da notificação e do fim do foco.
    assert.equal(model.pillNotice(notification, false, meeting('attention'), track, focus).kind, 'meeting');
    assert.equal(model.pillNotice(notification, false, meeting('now'), null, null).actionKind, 'join');
    assert.equal(model.pillNotice(focusDone, false, meeting('now'), null, null).kind, 'meeting');
    // Reunião calma: a notificação aparece primeiro, como antes, e a reunião volta quando ela expira.
    assert.equal(model.pillNotice(notification, false, meeting('calm'), null, null), notification);
    assert.equal(model.pillNotice(null, false, meeting('calm'), null, null).kind, 'meeting');
    // O aviso de teste pedido nas Configurações aparece na hora, mesmo com reunião em andamento.
    const sample = { kind: 'notification', title: 'Test' };
    assert.equal(model.pillNotice(sample, true, meeting('now'), null, null), sample);
    const waterSample = { kind: 'water', title: 'Test water' };
    assert.equal(model.pillNotice(waterSample, true, meeting('now'), null, null), waterSample);
    // Água fica atrás de qualquer reunião.
    assert.equal(model.pillNotice(water, false, meeting('calm'), null, null).kind, 'meeting');
    // Sem reunião, a ordem continua: serviço, música, foco.
    assert.equal(model.pillNotice(notification, false, null, track, focus), notification);
    assert.equal(model.pillNotice(water, false, null, track, focus), water);
    assert.equal(model.pillNotice(null, false, null, track, focus), track);
    assert.equal(model.pillNotice(null, false, null, null, focus), focus);
    assert.equal(model.pillNotice(null, false, null, null, null), null);
  });

  it('picks the readable text color for a solid pill fill', () => {
    const hex = (h) => ({ r: parseInt(h.slice(1, 3), 16) / 255, g: parseInt(h.slice(3, 5), 16) / 255, b: parseInt(h.slice(5, 7), 16) / 255 });
    assert.ok(Math.abs(model.contrast(hex('#000000'), hex('#ffffff')) - 21) < 0.01);
    // tokyo-night: texto claro some no vermelho; o fundo escuro do tema vence.
    const fg = hex('#c0caf5'), bg = hex('#1a1b26'), red = hex('#f7768e');
    assert.equal(model.readableOn(red, [fg, bg]), bg);
    assert.ok(model.contrast(bg, red) >= 4.5);
    // Vermelho escuro (flexoki-light): o texto claro é o legível.
    assert.equal(model.readableOn(hex('#af3029'), [hex('#fffcf0'), hex('#100f0f')]).r, hex('#fffcf0').r);
  });
});
