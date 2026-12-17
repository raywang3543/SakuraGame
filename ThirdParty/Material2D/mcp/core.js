import { open, mkdir, lstat } from 'node:fs/promises';
import { join, parse, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { bake, controls, defaults, mapNames, presets } from '../src/maps.js';
import { shade, initialLight, lightControls } from '../src/light.js';
import { decode, generate, inspect, outputName, png, settings } from '../src/node-maps.js';
import { sharedFragment, maxLinkBytes } from '../src/share.js';
import { host, previewPort } from '../web.mjs';

const sample = fileURLToPath(new URL('../public/court.webp', import.meta.url));
export const maxBytes = 32 * 1024 ** 2;
const maxReply = 4 * 1024 ** 2;

export function options() {
  return {
    controls,
    defaults,
    presets,
    mapNames,
    lightControls,
    initialLight,
    encoding: { normal: 'XYZ, +Y down unless flipY', engine2d: 'XY + specular mask, always +Y down' },
  };
}

async function source({ path, base64, example }) {
  if ([path, base64, example].filter((v) => v !== undefined).length !== 1)
    throw Error('请提供 path、base64、example 中的一项');
  let bytes;
  if (base64) {
    bytes = Buffer.from(base64, 'base64');
    if (!bytes.length || bytes.toString('base64').replace(/=+$/, '') !== base64.replace(/=+$/, ''))
      throw Error('无效的 base64 图片');
  } else {
    const file = await open(example ? sample : path, 'r');
    try {
      const stat = await file.stat();
      if (!stat.isFile() || stat.size > maxBytes) throw Error('需要不超过 32 MiB 的本地图片文件');
      bytes = await file.readFile();
    } finally {
      await file.close();
    }
  }
  if (bytes.length > maxBytes) throw Error('图片超过 32 MiB');
  const { image, format, width, height, alpha } = await inspect(bytes);
  if (!['jpeg', 'png', 'webp', 'heif'].includes(format)) throw Error('仅支持 JPEG、PNG、WebP、AVIF 图片');
  const name = path ? parse(path).name : example || 'image';
  return { image, bytes, meta: { name, format, width, height, alpha, size: bytes.length } };
}

export async function imageInfo(input) {
  return (await source(input)).meta;
}

export async function preview(input) {
  const { image, meta } = await source(input);
  const frame = await decode(image, input.maxEdge ?? 640);
  const params = settings(input.preset, input.params);
  const make = bake(frame, params, Math.max(frame.width, frame.height) / Math.max(meta.width, meta.height));
  const view = input.view ?? 'lit';
  const light = { ...initialLight, ...input.light };
  const pixels = view === 'lit' ? new Uint8ClampedArray(frame.data.length) : make(view);
  if (view === 'lit') shade({ ...frame, data: pixels }, frame.data, make('engine2d'), light);
  const data = await png(frame, pixels);
  return { info: { view, width: frame.width, height: frame.height, params, light }, data };
}

// Keep inline results small. Bulk export requires a separate, explicitly
// write-capable tool. Its files are created exclusively, never overwritten.
export async function convert(input, outputDir) {
  const { image, meta } = await source(input);
  const params = settings(input.preset, input.params);
  const maps = input.maps ?? mapNames;
  const folder = outputDir && resolve(outputDir);
  const files = [];
  let total = 0;
  if (folder) {
    // Fail the whole request before baking if even the last output exists.
    // Exclusive creation below still protects against concurrent writers.
    for (const type of [...maps, 'material']) {
      const path = join(folder, outputName(meta.name, type));
      const existing = await lstat(path).catch((err) => {
        if (err.code !== 'ENOENT') throw err;
      });
      if (existing) throw Error('输出文件已存在，未覆盖 ' + path);
    }
    await mkdir(folder, { recursive: true });
  }
  const created = [];
  try {
    for await (const { type, bytes } of generate(await decode(image), params, maps)) {
      const name = outputName(meta.name, type);
      const file = { name, type, size: bytes.length };
      if (folder) {
        file.path = join(folder, name);
        const handle = await open(file.path, 'wx');
        created.push(file.path);
        try {
          await handle.writeFile(bytes);
        } finally {
          await handle.close();
        }
      } else {
        total += bytes.length;
        if (total > maxReply) throw Error('结果超过 4 MiB，请用 export_maps 指定本地目录');
        file.base64 = bytes.toString('base64');
      }
      files.push(file);
    }
  } catch (error) {
    if (created.length) error.message += '；本次已写入 ' + created.join('、');
    throw error;
  }
  return { source: meta, params, files };
}

export async function editorLink(input) {
  const url = new URL(input.baseUrl ?? `http://${host}:${previewPort}/`);
  if (
    url.username ||
    url.password ||
    !(
      (url.protocol === 'http:' && ['localhost', '127.0.0.1', '[::1]'].includes(url.hostname)) ||
      (url.protocol === 'material2d:' && url.host === 'app' && url.pathname === '/')
    )
  )
    throw Error('仅支持本机 HTTP 或 material2d://app/ 链接');
  const params = settings(input.preset, input.params);
  const light = { ...initialLight, ...input.light };
  let data = input.example;
  if (input.path !== undefined || input.base64 !== undefined) {
    const { bytes, meta } = await source(input);
    if (bytes.length > maxLinkBytes) throw Error('内嵌图片上限 1 MiB，可省略图片生成参数链接后手动打开原图');
    data = (meta.format === 'heif' ? 'avif' : meta.format) + '.' + bytes.toString('base64url');
  }
  url.hash = sharedFragment(params, light, data);
  return { url: url.href, embedded: !!data && !input.example };
}
