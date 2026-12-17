// The CLI and MCP use the same EXIF orientation, color space and PNG encoding.
import sharp from 'sharp';
import { bake, checkSize, parameters, presets } from './maps.js';

export function settings(preset = 'general', values = {}) {
  if (!Object.hasOwn(presets, preset)) throw Error('未知材质预设');
  parameters(values);
  return parameters({ ...presets[preset][1], ...values });
}

export async function inspect(input) {
  const image = sharp(input, { limitInputPixels: 4096 ** 2 });
  const meta = await image.metadata();
  const { width, height } = meta.autoOrient ?? meta;
  checkSize(width, height);
  return {
    image: image.autoOrient().toColourspace('srgb').ensureAlpha(),
    width,
    height,
    format: meta.format,
    alpha: meta.hasAlpha,
  };
}

export async function decode(image, maxEdge) {
  if (maxEdge) image.resize(maxEdge, maxEdge, { fit: 'inside', withoutEnlargement: true });
  const {
    data,
    info: { width, height },
  } = await image.raw().toBuffer({ resolveWithObject: true });
  return { data, width, height };
}

export function png({ width, height }, pixels) {
  return sharp(pixels, { raw: { width, height, channels: 4 } })
    .png()
    .toBuffer();
}

// Yield each file separately to bound peak memory on full-resolution exports.
export async function* generate(source, params, maps) {
  const result = bake(source, params);
  for (const type of maps) yield { type, bytes: await png(source, result(type)) };
  yield { type: 'material', bytes: Buffer.from(JSON.stringify(params, null, 2) + '\n') };
}

export function outputName(name, type) {
  return name + '_' + type + (type === 'material' ? '.json' : '.png');
}
