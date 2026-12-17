import { test } from 'node:test';
import assert from 'node:assert/strict';
import { bake, parameters, presets, checkSize, mapNames } from '../src/maps.js';

function image(width, height, value) {
  const data = new Uint8Array(width * height * 4);
  for (let i = 0; i < width * height; i++) {
    const v = value(i % width, Math.floor(i / width));
    data.set(Array.isArray(v) ? v : [v, v, v, 255], i * 4);
  }
  return { width, height, data };
}
const pixel = (map, i) => [...map.slice(4 * i, 4 * i + 4)];

test('flat pixels stay flat for all presets and tiny tiled images', () => {
  for (const [, settings] of Object.values(presets)) {
    for (const tile of [true, false]) {
      const map = bake(
        image(1, 2, () => 127),
        { ...settings, tile, smooth: 12 },
      );
      assert.deepEqual(pixel(map('normal'), 0), [128, 128, 255, 255]);
      assert.deepEqual(pixel(map('normal'), 1), [128, 128, 255, 255]);
    }
  }
});

test('heights and normals follow increasing X and Y and inversion', () => {
  const input = image(5, 5, (x, y) => 20 + 12 * x + 22 * y);
  const forward = bake(input, { contrast: 1, smooth: 0, detail: 100 });
  const inverse = bake(input, { invert: true, contrast: 1, smooth: 0, detail: 100 });
  assert.deepEqual(pixel(forward('height'), 12), [88, 88, 88, 255]);
  assert.equal(pixel(inverse('height'), 12)[0], 167);
  const [r, g, b] = pixel(forward('normal'), 12);
  assert.ok(g < r && r < 128);
  assert.ok(Math.abs(Math.hypot(r - 127.5, g - 127.5, b - 127.5) - 127.5) < 1);
  assert.deepEqual(pixel(inverse('normal'), 12), [255 - r, 255 - g, b, 255]);
  assert.deepEqual(forward('specular'), inverse('specular'));
  assert.equal(bake(input, { strength: 0 })('normal')[2], 255);
});

test('only RGB normals change convention, packed XY stays Y-down with the exact specular mask', () => {
  const input = image(7, 5, (x, y) => x * 20 + y * 28);
  const base = bake(input, {});
  const flipped = bake(input, { flipY: true });
  const rgb = base('normal'),
    inverted = flipped('normal');
  const packed = flipped('engine2d'),
    spec = base('specular');
  assert.deepEqual(packed, base('engine2d'));
  for (let i = 0; i < 35; i++) {
    const [r, g, b, a] = pixel(rgb, i);
    assert.deepEqual(pixel(inverted, i), [r, 255 - g, b, a]);
    assert.deepEqual(pixel(packed, i), [r, g, spec[4 * i], a]);
  }
});

test('alpha is retained without dark rims from invisible RGB', () => {
  const input = image(5, 1, (x) => [170, 170, 170, [0, 128, 255, 128, 0][x]]);
  input.data[0] = 0;
  input.data[17] = 0;
  const result = bake(input);
  for (const key of mapNames) {
    const map = result(key);
    assert.deepEqual(pixel(map, 0), [0, 0, 0, 0]);
    assert.equal(pixel(map, 1)[3], 128);
    assert.equal(pixel(map, 2)[3], 255);
    if (key === 'normal') assert.deepEqual(pixel(map, 1), [128, 128, 255, 128]);
  }
});

test('tiling samples the opposite edge and smooth radius reduces sharp slopes', () => {
  const input = image(9, 1, (x) => (x === 8 ? 255 : 0));
  const opts = { smooth: 0, detail: 100 };
  const clamped = bake(input, opts)('normal');
  const wrapped = bake(input, { ...opts, tile: true })('normal');
  assert.equal(clamped[0], 128);
  assert.ok(wrapped[0] > 190);
  assert.ok(bake(input, { ...opts, smooth: 2 })('normal')[7 * 4] > clamped[7 * 4]);
});

test('specular responds to threshold and gain only', () => {
  const input = image(3, 1, (x) => [0, 151, 255][x]);
  const spec = bake(input, { gain: 1, threshold: 0 })('specular');
  assert.ok(spec[4] > 0 && spec[4] < 255);
  assert.equal(spec[8], 255);
  assert.equal(bake(input, { threshold: 60 })('specular')[4], 0);
  assert.equal(bake(input, { gain: 0 })('specular')[8], 0);
});

test('bad input, unsafe dimensions and invalid parameters fail before baking', () => {
  for (const settings of [
    { id: 42 },
    { smooth: 0.8 },
    { gain: -1 },
    { contrast: NaN },
    { tile: 1 },
    null,
    [],
  ]) {
    assert.throws(() => parameters(settings));
  }
  for (const args of [
    [0, 1],
    [8193, 1],
    [4096, 4097],
  ])
    assert.throws(() => checkSize(...args));
  assert.throws(() => bake({ width: 1, height: 1, data: new Uint8Array(3) }));
  assert.throws(() => bake(image(2, 2, () => 0))('unknown'));
});
