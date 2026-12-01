'use strict';

const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const REPO_ROOT = path.resolve(__dirname, '../..');
const PLUGIN_DIR = path.join(REPO_ROOT, 'shell-plugin');

function loadQmlJs(fileName, extraGlobals = {}, cache = new Map()) {
  const fullPath = path.isAbsolute(fileName) ? fileName : path.join(PLUGIN_DIR, fileName);
  const hasExtras = Object.keys(extraGlobals).length > 0;
  if (!hasExtras && cache.has(fullPath)) {
    return cache.get(fullPath);
  }

  const raw = fs.readFileSync(fullPath, 'utf8');
  const imports = {};
  const importRegex = /^\.import\s+"([^"]+)"\s+as\s+([A-Za-z_$][\w$]*)\s*$/gm;
  let match;
  while ((match = importRegex.exec(raw)) !== null) {
    const importedPath = path.resolve(path.dirname(fullPath), match[1]);
    imports[match[2]] = loadQmlJs(importedPath, {}, cache);
  }

  const stripped = raw
    .replace(/^\.pragma\s+library\s*$/gm, '')
    .replace(/^\.import\s+"[^"]+"\s+as\s+[A-Za-z_$][\w$]*\s*$/gm, '');

  const context = vm.createContext({ ...imports, ...extraGlobals });
  vm.runInContext(stripped, context, { filename: fullPath });

  if (!hasExtras) {
    cache.set(fullPath, context);
  }
  return context;
}

module.exports = {
  REPO_ROOT,
  PLUGIN_DIR,
  loadQmlJs,
};
