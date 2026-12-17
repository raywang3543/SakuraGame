import { bake, checkSize, mapNames } from './maps.js';
import { encode } from 'fast-png';
import { zipSync, strToU8 } from 'fflate';

let source;

function rasterize(bitmap, scale) {
  const w = Math.max(1, Math.round(bitmap.width * scale));
  const h = Math.max(1, Math.round(bitmap.height * scale));
  const canvas = new OffscreenCanvas(w, h);
  const ctx = canvas.getContext('2d', { willReadFrequently: true });
  ctx.imageSmoothingQuality = 'high';
  ctx.drawImage(bitmap, 0, 0, w, h);
  return ctx.getImageData(0, 0, w, h);
}

async function openImage(file, small) {
  const bitmap = await createImageBitmap(file);
  try {
    const { width, height } = bitmap;
    checkSize(width, height);
    const scale = Math.min(
      1,
      (small ? 780 : 1800) / Math.max(width, height),
      Math.sqrt(2100000 / (width * height)),
    );
    const preview = rasterize(bitmap, scale);
    source = { file, width, height, preview, scale };
    postMessage({ type: 'opened', width, height, preview });
  } finally {
    bitmap.close();
  }
}

async function exportMaps({ params, which, name }) {
  const { file, width, height, preview, scale } = source;
  let original = preview;
  if (scale < 1) {
    const image = await createImageBitmap(file);
    try {
      original = rasterize(image, 1);
    } finally {
      image.close();
    }
  }
  const result = bake(original, params);
  const files = {};
  for (const type of which === 'all' ? mapNames : [which]) {
    const data = new Uint8Array(result(type).buffer);
    files[name + '_' + type + '.png'] = encode({ width, height, data, channels: 4 });
  }
  if (which === 'all') {
    files[name + '_material.json'] = strToU8(JSON.stringify(params, null, 2) + '\n');
    const bytes = zipSync(files, { level: 0 });
    postMessage({ type: 'file', name: name + '_maps.zip', bytes }, [bytes.buffer]);
  } else {
    const [filename, bytes] = Object.entries(files)[0];
    postMessage({ type: 'file', name: filename, bytes }, [bytes.buffer]);
  }
}

self.onmessage = async ({ data }) => {
  try {
    if (data.type === 'open') return await openImage(data.file, data.small);
    if (data.type === 'export') return await exportMaps(data);
    const make = bake(source.preview, data.params, source.scale);
    const maps = Object.fromEntries(mapNames.map((key) => [key, make(key)]));
    postMessage(
      { type: 'maps', maps },
      Object.values(maps).map((map) => map.buffer),
    );
  } catch (error) {
    postMessage({
      type: 'error',
      message:
        error.name === 'InvalidStateError' ? '无法解码图片，请选择有效的 PNG、JPEG 或 WebP。' : error.message,
    });
  }
};
