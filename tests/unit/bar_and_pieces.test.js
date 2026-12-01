'use strict';

const assert = require('node:assert/strict');
const { describe, it } = require('node:test');
const { loadQmlJs } = require('../helpers/load_qml_js');

const barLayout = loadQmlJs('BarLayout.js');
const pieceOptions = loadQmlJs('PieceOptions.js', { Qt: { rgba: (r, g, b, a) => ({ r, g, b, a }) } });
const previewModel = loadQmlJs('PreviewModel.js');
const layoutProfiles = loadQmlJs('LayoutProfiles.js');
const glyphs = loadQmlJs('Glyphs.js');

describe('BarLayout migrations, uniqueness, and bounds', () => {
  it('migrates legacy items without mutating input and enforces piece limits', () => {
    const layout = barLayout.current({});
    assert.equal(layout.some((x) => x.id === 'device'), false);
    assert.equal(new Set(layout.map((x) => x.id)).size, layout.length);
    assert.equal(layout.find((x) => x.id === 'date').enabled, true);
    assert.equal(barLayout.current({ show_date: false }).find((x) => x.id === 'date').enabled, false);

    const old = [
      { id: 'device', enabled: true },
      { id: 'previous', enabled: false },
      { id: 'next', enabled: true },
      { id: 'clock', enabled: true, color: '#123456' },
    ];
    const before = JSON.stringify(old);
    const result = barLayout.current({ bar_layout: old });
    assert.equal(JSON.stringify(old), before);
    assert.equal(
      JSON.stringify(result),
      JSON.stringify([
        { id: 'controls', enabled: true },
        { id: 'clock', enabled: true, color: '#123456' },
      ])
    );

    assert.equal(barLayout.current({ bar_layout: [{ id: 'device', enabled: true }, { id: 'clock', enabled: true }] }).length, 1);
    assert.equal(
      barLayout.current({ bar_layout: [{ id: 'play', enabled: true }, { id: 'controls', enabled: false }] }).filter((x) => x.id === 'controls').length,
      1
    );
    assert.equal(barLayout.current({ bar_layout: [{ id: 'clock' }] }).length, barLayout.current({}).length);
    assert.equal(barLayout.current({ bar_layout: Array(65).fill({ id: 'clock', enabled: true }) }).length, barLayout.current({}).length);
  });
});

describe('PieceOptions date/clock formatting, colors, and bounds', () => {
  it('formats date & clock patterns and validates colors, spacing, and per-piece options', () => {
    assert.equal(pieceOptions.datePattern({}), 'ddd MMM d');
    assert.equal(
      pieceOptions.datePattern({ date_order: 'dmy', month_format: 'MM', day_format: 'dd', year_format: 'yyyy', weekday_format: 'none' }),
      'dd/MM/yyyy'
    );
    assert.equal(
      pieceOptions.datePattern({ date_order: 'ymd', month_format: 'MM', day_format: 'dd', year_format: 'yy', weekday_format: 'none', date_separator: '-' }),
      'yy-MM-dd'
    );
    assert.equal(
      pieceOptions.datePattern({ date_order: 'dmy', month_format: 'MMMM', year_format: 'yyyy', weekday_format: 'dddd' }),
      'dddd d MMMM yyyy'
    );
    assert.equal(pieceOptions.datePattern({ year_format: '<img>', date_order: null }), 'ddd MMM d');

    assert.equal(pieceOptions.clockPattern({}, true), 'HH:mm');
    assert.equal(pieceOptions.clockPattern({}, false), 'h:mm AP');
    assert.equal(pieceOptions.clockPattern({ clock_mode: '12h', clock_seconds: true }, true), 'h:mm:ss AP');

    assert.equal(pieceOptions.fontLimit(26, 1), 20);
    assert.equal(pieceOptions.fontLimit(20, 1), 14);
    assert.equal(pieceOptions.imageLimit(26, 1), 20);
    assert.equal(pieceOptions.fontSize({ font_size: 20 }, 12, 20, 1), 14);
    assert.equal(pieceOptions.fontSize({ font_size: 999 }, 12, 26, 1), 12);

    assert.equal(pieceOptions.spacing(2), 2);
    assert.equal(pieceOptions.spacing(16), 16);
    assert.equal(pieceOptions.spacing(0), 6);
    assert.equal(pieceOptions.spacing(17), 6);
    assert.equal(pieceOptions.spacing('8'), 6);

    for (const color of ['#7aa2f7', 'rgba(68,170,136,0.42)', 'rgb(255,0,1)']) {
      assert.equal(pieceOptions.validColor(color), true);
    }
    for (const color of ['<img src=x>', 'rgba(999,0,0,1)', 'rgba(0,0,0,2)', 'rgba(0,0,0,.)', null]) {
      assert.equal(pieceOptions.validColor(color), false);
    }
    for (const [key, val] of [
      ['font_size', 7],
      ['font_size', 21],
      ['font_size', true],
      ['font_size', NaN],
      ['font_family', 'x\n'],
      ['font_family', 'a'.repeat(161)],
      ['image_size', 23],
      ['eq_width', 49],
      ['text_width', 261],
      ['volume_always', 'yes'],
      ['date_separator', '<'],
    ]) {
      assert.equal(pieceOptions.valid(key, val), false);
    }
    for (const [key, val] of [
      ['font_size', 8],
      ['font_size', 20],
      ['font_family', 'DejaVu Sans'],
      ['color', '#00aa88'],
      ['image_size', 22],
      ['volume_always', true],
      ['year_format', 'yyyy'],
    ]) {
      assert.equal(pieceOptions.valid(key, val), true);
    }

    assert.equal(pieceOptions.color('<img>', '#ffffff'), '#ffffff');
    assert.equal(pieceOptions.color('#7aa2f7', '#ffffff'), '#7aa2f7');
    assert.equal(pieceOptions.color('rgba(68,170,136,0.42)', '#ffffff').a, 0.42);
    assert.equal(pieceOptions.color('rgba(68,170,136,0.42)', '#ffffff').r, 68 / 255);
  });
});

describe('PreviewModel, LayoutProfiles, and Glyphs', () => {
  it('builds non-mutating preview layouts with hidden selection support', () => {
    const layout = [
      { id: 'clock', enabled: true, font_size: 18 },
      { id: 'title', enabled: false, color: '#7aa2f7' },
      { id: 'volume', enabled: true, volume_always: false },
    ];
    const before = JSON.stringify(layout);
    const demo = previewModel.layout(layout, 1);
    assert.equal(JSON.stringify(layout), before);
    assert.equal(demo[1].enabled, true);
    assert.equal(demo[1].previewHidden, true);
    assert.equal(demo[1].color, '#7aa2f7');
    assert.equal(demo[1].previewIndex, 1);
    assert.equal(demo[0].font_size, 18);
    assert.equal(demo[2].volume_always, false);
    assert.equal(previewModel.layout(layout, -1)[1].enabled, false);
    assert.equal(previewModel.layout(layout, 99)[1].enabled, false);
    assert.equal(previewModel.layout(null, 0).length, 0);
    assert.equal(previewModel.layout(Array(65).fill({ id: 'clock', enabled: true }), 0).length, 0);
  });

  it('serializes and parses LayoutProfiles while stripping personal config fields', () => {
    const rawSettings = layoutProfiles.settings(
      {
        bar_spacing: 12,
        city: 'Private City',
        agenda_sources: { secret: 'url' },
        bar_layout: [
          { id: 'clock', enabled: true, color: '#7aa2f7', bad_key: 123 },
          { id: 'separator', enabled: true, text: ' | ' },
        ],
      },
      false
    );
    assert.equal(rawSettings.bar_spacing, 12);
    assert.equal('city' in rawSettings, false);
    assert.equal('agenda_sources' in rawSettings, false);
    assert.equal(rawSettings.bar_layout[0].bad_key, undefined);

    const exported = layoutProfiles.serialize({ name: 'Workday', settings: rawSettings });
    const parsed = layoutProfiles.parse(exported);
    assert.equal(parsed.name, 'Workday');
    assert.equal(parsed.settings.bar_spacing, 12);
    assert.equal(layoutProfiles.parse('{"kind":"omarchy-island-layout","version":2}'), null);
    assert.equal(layoutProfiles.nameOf('bad\nname'), '');
  });

  it('returns Nerd Font glyphs for known bar pieces and empty string for unknown ids', () => {
    assert.ok(glyphs.forItem('clock').length > 0);
    assert.ok(glyphs.forItem('weather').length > 0);
    assert.equal(glyphs.forItem('unknown-piece'), '');
  });
});
