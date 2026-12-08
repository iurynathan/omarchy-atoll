'use strict';

const assert = require('node:assert/strict');
const { describe, it } = require('node:test');
const { runQsTest } = require('../helpers/qs_harness');

describe('Quickshell runtime harness', () => {
  it('fails when the fixture or the plugin logs a script error, even if the marker is printed', async () => {
    await assert.rejects(
      runQsTest({
        qmlFile: 'harness_errors.qml',
        expectMarker: 'ISLAND_HARNESS_ERRORS_OK',
        timeoutMs: 10000,
      }),
      (error) => {
        const [errors, log] = error.message.split('--- qs log ---');
        assert.match(errors, /QML script errors logged for harness_errors\.qml/);
        assert.match(errors, /@shell\.qml\[\d+:-?\d+\]: Error: x/);
        assert.match(errors, /@shell\.qml\[\d+:-?\d+\]: TypeError\s*$/m);
        assert.match(errors, /@shell\.qml\[\d+:-?\d+\]: texto lançado/);
        assert.match(errors, /@shell\.qml\[\d+:-?\d+\]: ProbeError: nome próprio/);
        assert.match(errors, /@shell\.qml\[\d+:-?\d+\]: Unable to assign calendar source/);
        assert.doesNotMatch(errors, /Unable to assign \[undefined\] to bool/);
        assert.doesNotMatch(errors, /Binding loop detected/);
        assert.match(log, /Unable to assign \[undefined\] to bool/);
        assert.match(log, /Binding loop detected/);
        assert.match(errors, /shell-plugin\/ServiceModel\.js\[\d+:-?\d+\]: TypeError: /);
        assert.doesNotMatch(errors, /aviso permitido/);
        assert.match(log, /ISLAND_HARNESS_ERRORS_OK/);
        return true;
      }
    );
  });
});
