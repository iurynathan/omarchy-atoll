'use strict';

const assert = require('node:assert/strict');
const { describe, it } = require('node:test');
const { loadQmlJs } = require('../helpers/load_qml_js');

const model = loadQmlJs('AgendaDescription.js');

describe('AgendaDescription HTML sanitizer and rich-text formatter', () => {
  it('preserves safe structural tags and escapes raw HTML entities and newlines', () => {
    assert.equal(
      model.toRichText('Intro<br><ul><li><span>One</span></li><li><b>Two</b></li></ul>'),
      'Intro<br><ul><li>One</li><li><b>Two</b></li></ul>'
    );
    assert.equal(
      model.toRichText('A &amp; B\n3 < 4 &lt;img src=x&gt;'),
      'A &amp; B<br>3 &lt; 4 &lt;img src=x&gt;'
    );
    assert.equal(model.toRichText('<b>One<i>Two'), '<b>One<i>Two</i></b>');
  });

  it('strips dangerous elements, inline handlers, comments, and SVG/script blocks', () => {
    assert.equal(
      model.toRichText('<img src="https://example.invalid/pixel"><style>body { color:red }</style><p onclick="evil()" style="background:url(x)">Safe</p>'),
      '<p>Safe</p>'
    );
    assert.equal(
      model.toRichText('before<!-- <img src=x> --><svg><a href="https://example.invalid">hidden</a></svg><script>hidden</script>after'),
      'beforeafter'
    );
  });

  it('allows only clean HTTPS links and safe hex link colors', () => {
    assert.equal(
      model.toRichText('<a href="https://example.invalid/?a=1&amp;b=2" target="_blank">Notes</a>'),
      '<a href="https://example.invalid/?a=1&amp;b=2">Notes</a>'
    );
    const unsafeLinks = [
      'javascript:alert(1)',
      'jav&#x61;script&colon;alert(1)',
      'https:&#x9;//example.invalid',
      'file:///etc/passwd',
      'data:text/html,example',
      '//example.invalid',
      'https://user@example.invalid/',
      'http://example.invalid',
      'https://example.invalid/&quot;onclick=&quot;x',
    ];
    for (const unsafe of unsafeLinks) {
      assert.equal(model.toRichText(`<a href="${unsafe}">Link label</a>`), 'Link label');
    }
    assert.equal(model.toRichText('<a title="href=https://example.invalid">No link</a>'), 'No link');
    assert.equal(
      model.toRichText('<a href="https://example.invalid/">Link</a>', '#a9b1d6'),
      '<a href="https://example.invalid/" style="color:#a9b1d6">Link</a>'
    );
    assert.equal(
      model.toRichText('<a href="https://example.invalid/">Link</a>', 'red;background:url(x)'),
      '<a href="https://example.invalid/">Link</a>'
    );
  });
});
