import { after, before, test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, readFile, writeFile, rm, readdir } from 'node:fs/promises';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { fileURLToPath } from 'node:url';
import { Client } from '@modelcontextprotocol/client';
import { StdioClientTransport } from '@modelcontextprotocol/client/stdio';
import sharp from 'sharp';
import { bake, mapNames } from '../src/maps.js';
import { readFragment } from '../src/share.js';

let dir, path, base64;
const client = new Client({ name: 'material2d-test', version: '1.0.0' });
const call = (name, args = {}) => client.callTool({ name, arguments: args });
function json(result) {
  assert.ok(!result.isError, result.content[0]?.text);
  return JSON.parse(result.content[0].text);
}
const width = 48,
  height = 37;
const data = Buffer.alloc(width * height * 4);
before(async () => {
  dir = await mkdtemp(join(tmpdir(), 'material2d-mcp-'));
  path = join(dir, '石板 1.png');
  for (let i = 0; i < data.length; i++) data[i] = i % 4 === 3 ? (i === 3 ? 0 : 255) : i % 239;
  const bytes = await sharp(data, { raw: { width, height, channels: 4 } })
    .png()
    .toBuffer();
  await writeFile(path, bytes);
  base64 = bytes.toString('base64');
  await client.connect(
    new StdioClientTransport({
      command: process.execPath,
      args: [fileURLToPath(new URL('server.mjs', import.meta.url))],
      cwd: dir,
    }),
  );
});
after(async () => {
  await client.close();
  if (dir) await rm(dir, { recursive: true });
});

test('stdio discovery and write annotations', async () => {
  const { tools } = await client.listTools();
  assert.deepEqual(tools.map((t) => t.name).sort(), [
    'create_editor_link',
    'export_maps',
    'generate_maps',
    'image_info',
    'list_material_options',
    'preview_material',
  ]);
  for (const tool of tools) assert.equal(tool.annotations.readOnlyHint, tool.name !== 'export_maps');
  const options = json(await call('list_material_options'));
  assert.equal(options.presets.metal[1].strength, 3.5);
  assert.deepEqual(options.mapNames, mapNames);
});

test('image_info accepts Unicode paths, bytes and the bundled sample from any cwd', async () => {
  const info = json(await call('image_info', { path }));
  assert.equal(info.width, width);
  assert.equal(info.height, height);
  assert.equal(info.alpha, true);
  assert.equal(json(await call('image_info', { base64 })).format, 'png');
  assert.equal(json(await call('image_info', { example: 'court' })).width, 1672);
});

test('generate_maps matches the material core, including alpha and Y convention', async () => {
  const result = json(
    await call('generate_maps', { base64, preset: 'stone', params: { flipY: true, strength: 3 } }),
  );
  assert.equal(result.params.strength, 3);
  assert.equal(result.params.detail, 80);
  const expected = bake({ data, width, height }, result.params);
  assert.equal(result.files.length, 5);
  for (const file of result.files) {
    const bytes = Buffer.from(file.base64, 'base64');
    assert.equal(bytes.length, file.size);
    if (file.type === 'material') assert.deepEqual(JSON.parse(bytes), result.params);
    else assert.deepEqual(await sharp(bytes).raw().toBuffer(), Buffer.from(expected(file.type)));
  }
});

test('export_maps writes selected maps and refuses to overwrite files', async () => {
  const args = { path, maps: ['engine2d'], outputDir: join(dir, 'out') };
  const { files } = json(await call('export_maps', args));
  assert.deepEqual(
    files.map((f) => f.name),
    ['石板 1_engine2d.png', '石板 1_material.json'],
  );
  const original = await readFile(files[0].path);
  assert.equal((await call('export_maps', { ...args, params: { invert: true } })).isError, true);
  assert.deepEqual(await readFile(files[0].path), original);
  assert.equal((await call('export_maps', { ...args, maps: ['height'] })).isError, true);
  assert.equal((await readdir(args.outputDir)).length, 2);
});

test('lighting and map previews return PNGs and respond to lamp position', async () => {
  const first = await call('preview_material', { path, maxEdge: 32, light: { x: 0.1 } });
  assert.equal(json(first).width, 32);
  assert.equal(first.content[1].mimeType, 'image/png');
  const second = await call('preview_material', { path, maxEdge: 32, light: { x: 0.9 } });
  assert.notEqual(first.content[1].data, second.content[1].data);
  const normal = await call('preview_material', { path, view: 'normal' });
  const meta = await sharp(Buffer.from(normal.content[1].data, 'base64')).metadata();
  assert.equal(meta.width, width);
});

test('web and desktop editor links round-trip embedded pixels, config and light', async () => {
  for (const baseUrl of ['http://127.0.0.1:7010/', 'material2d://app/']) {
    const { url } = json(
      await call('create_editor_link', { path, preset: 'metal', light: { height: 39 }, baseUrl }),
    );
    assert.ok(url.startsWith(baseUrl + '#material='));
    const state = readFragment(new URL(url).hash);
    assert.equal(state.params.threshold, 24);
    assert.equal(state.light.height, 39);
    assert.equal(Buffer.from(await state.file.arrayBuffer()).toString('base64'), base64);
  }
  const config = json(await call('create_editor_link', { params: { gain: 0 } }));
  assert.equal(config.embedded, false);
  assert.equal(new URL(config.url).origin, 'http://127.0.0.1:7010');
  assert.equal(readFragment(new URL(config.url).hash).params.gain, 0);
  const sample = json(await call('create_editor_link', { example: 'court' }));
  assert.equal(sample.embedded, false);
  assert.equal(readFragment(new URL(sample.url).hash).example, 'court');
});

test('invalid inputs are rejected without disrupting the stdio session', async () => {
  for (const [name, args] of [
    ['image_info', {}],
    ['image_info', { base64, path }],
    ['image_info', { base64: '!' }],
    ['preview_material', { path, light: { power: 5 } }],
    ['generate_maps', { path, params: { gain: -1 } }],
    ['generate_maps', { path, params: { unknown: true } }],
    ['generate_maps', { path, maps: ['height', 'height'] }],
    ['create_editor_link', { baseUrl: 'https://example.com/' }],
    ['create_editor_link', { example: 'court', path }],
  ])
    assert.equal((await call(name, args)).isError, true, name);
  assert.ok(json(await call('list_material_options')).defaults);
});
