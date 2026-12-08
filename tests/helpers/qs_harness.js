'use strict';

const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { REPO_ROOT, PLUGIN_DIR } = require('./load_qml_js');

const QML_FIXTURES_DIR = path.join(REPO_ROOT, 'tests', 'qml');
const OMARCHY_SHELL_DIR = '/usr/share/omarchy/shell';

function createSandbox({ files = {}, mocks = {} } = {}) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'island-qs-'));
  const homeDir = path.join(dir, 'home');
  const configDir = path.join(dir, 'config');
  const stateDir = path.join(dir, 'state');
  const cacheDir = path.join(dir, 'cache');
  const binDir = path.join(dir, 'bin');

  for (const sub of [homeDir, configDir, stateDir, cacheDir, binDir]) {
    fs.mkdirSync(sub, { recursive: true });
  }

  fs.symlinkSync(path.join(OMARCHY_SHELL_DIR, 'Commons'), path.join(dir, 'Commons'));
  fs.symlinkSync(path.join(OMARCHY_SHELL_DIR, 'Ui'), path.join(dir, 'Ui'));

  const writeFile = (relPath, content, mode) => {
    const fullPath = path.join(dir, relPath);
    fs.mkdirSync(path.dirname(fullPath), { recursive: true });
    const text =
      typeof content === 'string' || Buffer.isBuffer(content)
        ? content
        : JSON.stringify(content, null, 2) + '\n';
    fs.writeFileSync(fullPath, text);
    if (mode !== undefined) {
      fs.chmodSync(fullPath, mode);
    }
    return fullPath;
  };

  const readFile = (relPath) => fs.readFileSync(path.join(dir, relPath), 'utf8');
  const exists = (relPath) => fs.existsSync(path.join(dir, relPath));
  const removeFile = (relPath) => fs.rmSync(path.join(dir, relPath), { force: true });

  const allMocks = {
    'secret-tool': '#!/usr/bin/env bash\nexit 1\n',
    ...mocks,
  };

  for (const [name, script] of Object.entries(allMocks)) {
    const body = script.startsWith('#!') ? script : `#!/usr/bin/env bash\nset -euo pipefail\n${script}\n`;
    writeFile(path.join('bin', name), body, 0o755);
  }

  for (const [relPath, content] of Object.entries(files)) {
    writeFile(relPath, content);
  }

  const runQml = ({ qmlFile, expectMarker, env = {}, timeoutMs = 15000 }) => {
    const sourcePath = path.isAbsolute(qmlFile) ? qmlFile : path.join(QML_FIXTURES_DIR, qmlFile);
    const rawQml = fs.readFileSync(sourcePath, 'utf8');
    const stagedQml = rawQml.replaceAll('"../../shell-plugin', `"file://${PLUGIN_DIR}`);
    const entryPath = writeFile('shell.qml', stagedQml);

    const mergedEnv = {
      ...process.env,
      HOME: homeDir,
      XDG_CONFIG_HOME: configDir,
      XDG_STATE_HOME: stateDir,
      XDG_CACHE_HOME: cacheDir,
      ISLAND_TEST_DIR: dir,
      ISLAND_I18N_DIR: `file://${path.join(PLUGIN_DIR, 'i18n')}`,
      PATH: `${binDir}:${process.env.PATH || ''}`,
      ...env,
    };

    const proc = spawnSync('qs', ['-p', entryPath], {
      cwd: dir,
      env: mergedEnv,
      encoding: 'utf8',
      timeout: timeoutMs,
      killSignal: 'SIGKILL',
    });

    const log = `${proc.stdout || ''}${proc.stderr || ''}`;
    if (proc.error) {
      assert.fail(`qs execution failed for ${qmlFile}: ${proc.error.message}\n--- qs log ---\n${log}`);
    }
    assert.equal(
      proc.status,
      0,
      `qs exited with status ${proc.status} (signal ${proc.signal}) for ${qmlFile}\n--- qs log ---\n${log}`
    );
    // Um throw em Timer ou handler do QML não derruba o qs: vira só um aviso
    // "scene: arquivo.qml[linha:coluna]: <exceção>" no log. Na categoria scene, uma
    // linha que começa pelo arquivo .qml ou .js e [linha:coluna] é exceção JS
    // (qualquer tipo, inclusive throw de texto), menos o aviso de binding
    // "Unable to assign [undefined] to bool". Ciclo de binding ("QML X at ..."),
    // portal, console.warn e console.error não entram.
    const plainLog = log.replace(/\x1b\[[0-9;]*m/g, '');
    const scriptErrors = plainLog
      .split('\n')
      .filter((line) =>
        /^\s*(?:WARN|ERROR) scene: (?:@|file:\/\/)[^[]*\.(?:qml|js)\[-?\d+:-?\d+\]: (?!Unable to assign (?:\[[^\]]+\]|\S+) to \S+\s*$)/.test(line)
      );
    if (scriptErrors.length) {
      assert.fail(`QML script errors logged for ${qmlFile}:\n${scriptErrors.join('\n')}\n--- qs log ---\n${plainLog}`);
    }
    if (expectMarker) {
      assert.ok(
        log.includes(expectMarker),
        `Expected marker "${expectMarker}" not found for ${qmlFile}\n--- qs log ---\n${log}`
      );
    }
    return { log, status: proc.status };
  };

  const cleanup = () => {
    if (!process.env.KEEP_TEST_TMP) {
      fs.rmSync(dir, { recursive: true, force: true });
    }
  };

  return {
    dir,
    homeDir,
    configDir,
    stateDir,
    cacheDir,
    binDir,
    writeFile,
    readFile,
    exists,
    removeFile,
    runQml,
    cleanup,
  };
}

async function runQsTest({ qmlFile, expectMarker, files, mocks, env, timeoutMs, setup, verify }) {
  const sandbox = createSandbox({ files, mocks });
  try {
    const extraEnv = setup ? (await setup(sandbox)) || {} : {};
    const result = sandbox.runQml({
      qmlFile,
      expectMarker,
      env: { ...extraEnv, ...env },
      timeoutMs,
    });
    if (verify) {
      await verify(sandbox, result);
    }
    return result;
  } finally {
    sandbox.cleanup();
  }
}

module.exports = {
  QML_FIXTURES_DIR,
  createSandbox,
  runQsTest,
};
