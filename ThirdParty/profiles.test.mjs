// Exercise each standalone setup script without touching installed tools or user builds.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { cpSync, existsSync, globSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';

const base = import.meta.dirname;
const shared = readFileSync(join(base, 'piskel/tooling/profiles.mjs'), 'utf8');

for (const tool of ['BehaviorTrees', 'DualGridTiles', 'Material2D', 'MidiConverter', 'PlinkFX', 'VegetationStudio', 'piskel']) {
  test(tool + ' restores runtime dependencies after a failed build', t => {
    const source = join(base, tool);
    const dir = mkdtempSync(join(tmpdir(), tool + ' setup '));
    t.after(() => rmSync(dir, { recursive: true, force: true, maxRetries: 5 }));
    assert.equal(readFileSync(join(source, 'tooling/profiles.mjs'), 'utf8'), shared);
    for (const file of ['pnpm-lock.yaml', 'pnpm-workspace.yaml', 'patches', 'tooling/profiles.mjs',
      'tooling/setup.mjs', ...globSync('{apps,packages,tooling}/*/package.json', { cwd: source })]) {
      cpSync(join(source, file), join(dir, file), { recursive: true });
    }

    // The fake compiler must find the real build dependency before failing.
    const pkg = JSON.parse(readFileSync(join(source, 'package.json'), 'utf8'));
    const dep = tool === 'DualGridTiles' ? 'esbuild' : 'vite';
    const workspace = tool === 'BehaviorTrees' ? 'apps/editor/' : '';
    const path = workspace + 'node_modules/' + dep + '/package.json';
    for (const script of Object.keys(pkg.scripts)) {
      if (script.startsWith('internal:')) pkg.scripts[script] = 'node fail.cjs';
    }
    writeFileSync(join(dir, 'package.json'), JSON.stringify(pkg));
    writeFileSync(join(dir, 'fail.cjs'),
      `require('./${path}'); console.error('Simulated compiler failure'); process.exit(1)`);
    const result = spawnSync(process.execPath, ['tooling/setup.mjs', 'compile'], {
      cwd: dir, encoding: 'utf8', timeout: 180000,
    });
    assert.equal(result.stdout, '');
    assert.match(result.stderr, /Simulated compiler failure/, result.stderr);
    assert.notEqual(result.status, 0);
    assert.ok(!existsSync(join(dir, '.' + pkg.name + '-setup.lock')));
    assert.ok(!existsSync(join(dir, path)));
    assert.ok(!readdirSync(join(dir, 'node_modules/.pnpm')).some(name => name.startsWith(dep + '@')));
    assert.ok(existsSync(join(dir, 'node_modules/electron/shared-runtime.cjs')));
    for (const name of Object.keys(pkg.dependencies ?? {})) {
      assert.ok(existsSync(join(dir, 'node_modules', name, 'package.json')), name);
    }
  });
}
