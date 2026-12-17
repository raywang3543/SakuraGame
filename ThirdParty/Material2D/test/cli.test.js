import { execFileSync } from 'node:child_process';
import { mkdtemp, readFile, writeFile, rm } from 'node:fs/promises';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { fileURLToPath } from 'node:url';
import assert from 'node:assert/strict';
import { test } from 'node:test';
import sharp from 'sharp';
import { bake, mapNames, parameters, presets } from '../src/maps.js';

const cli = fileURLToPath(new URL('../cli.js', import.meta.url));
const run = (...args) => execFileSync(process.execPath, [cli, ...args], { stdio: 'pipe' });

test('CLI generates lossless PNGs and a reusable preset, including alpha', async (t) => {
  const dir = await mkdtemp(join(tmpdir(), 'material2d-'));
  t.after(() => rm(dir, { recursive: true }));
  const input = join(dir, '叶 片.png');
  const config = join(dir, 'override.json');
  const data = Uint8Array.from([255, 0, 53, 0, 128, 14, 249, 128, 45, 226, 90, 255, 220, 210, 11, 255]);
  const raw = { width: 2, height: 2, channels: 4 };
  await sharp(data, { raw }).png().toFile(input);
  await writeFile(config, JSON.stringify({ flipY: true, strength: 7 }));
  run(input, '--preset', 'metal', '--config', config);
  const prefix = join(dir, '叶 片-maps', '叶 片_');
  const expected = parameters({ ...presets.metal[1], flipY: true, strength: 7 });
  assert.deepEqual(JSON.parse(await readFile(prefix + 'material.json')), expected);
  const result = bake({ ...raw, data }, expected);
  for (const name of mapNames) {
    const { info, data } = await sharp(prefix + name + '.png')
      .raw()
      .toBuffer({ resolveWithObject: true });
    assert.equal(info.width, 2);
    assert.equal(info.height, 2);
    assert.deepEqual([...data], [...result(name)]);
  }
  const dest = join(dir, 'second');
  run(input, '--config', prefix + 'material.json', '--out', dest);
  assert.deepEqual(await readFile(join(dest, '叶 片_normal.png')), await readFile(prefix + 'normal.png'));
  assert.throws(() => run(input, '--preset', 'undefined'), /未知材质预设/);
});

test('CLI respects EXIF orientation before computing normals', async (t) => {
  const dir = await mkdtemp(join(tmpdir(), 'material-orientation-'));
  t.after(() => rm(dir, { recursive: true }));
  const input = join(dir, 'wall.jpg');
  await sharp({ create: { width: 4, height: 8, channels: 3, background: '#aa8866' } })
    .withMetadata({ orientation: 6 })
    .jpeg()
    .toFile(input);
  run(input);
  const meta = await sharp(join(dir, 'wall-maps', 'wall_height.png')).metadata();
  assert.equal(meta.width, 8);
  assert.equal(meta.height, 4);
});
