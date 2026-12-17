// Run from SakuraGame after installing all six tools. Also exercises concurrent first use.
import assert from 'node:assert/strict';
import { execFile } from 'node:child_process';
import { existsSync, readFileSync, realpathSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { promisify } from 'node:util';

const root = resolve(import.meta.dirname, '../ThirdParty');
const tools = ['BehaviorTrees', 'DualGridTiles', 'Material2D', 'MidiConverter', 'PlinkFX', 'VegetationStudio'];
const run = promisify(execFile);
const env = { ...process.env };
delete env.ELECTRON_OVERRIDE_DIST_PATH;
const results = await Promise.all(tools.map(async name => {
  const repo = join(root, name);
  const cwd = name === 'BehaviorTrees' ? join(repo, 'apps/editor-desktop') : repo;
  const version = JSON.parse(readFileSync(join(cwd, 'package.json'))).devDependencies.electron;
  const { stdout } = await run(process.execPath, ['-p', "require('electron')"], { cwd, env });
  const executable = stdout.trim();
  const bin = process.platform === 'darwin' ? 'Electron.app/Contents/MacOS/Electron'
    : process.platform === 'win32' ? 'electron.exe' : 'electron';
  const expected = join(root, '.electron', version, process.platform + '-' + process.arch, bin);
  assert.equal(realpathSync(executable), realpathSync(expected), name);
  assert.ok(!existsSync(join(cwd, 'node_modules/electron/dist')), name + ' has a private runtime');
  const legacy = join(repo, 'node_modules/.pnpm', 'electron@' + version, 'node_modules/electron/dist');
  assert.ok(!existsSync(legacy), name + ' still has a previous runtime in ' + legacy);
  return { name, version, executable, patch: readFileSync(join(repo, 'patches/electron.patch'), 'utf8') };
}));
for (const result of results) {
  assert.equal(result.executable, results[0].executable, result.name);
  assert.equal(result.patch, results[0].patch, result.name);
}
const { executable, version } = results[0];
const { stdout } = await run(executable, ['-p', 'process.versions.electron'], {
  env: { ...env, ELECTRON_RUN_AS_NODE: '1' },
});
assert.equal(stdout.trim(), version);
console.log(tools.length + ' clients use Electron ' + version + ' at ' + executable);
