// All material parameters are shared by the worker, CLI and inspector.
export const controls = {
  contrast: ['高度对比', 0, 3, 0.01, 1.35],
  smooth: ['平滑半径', 0, 12, 1, 1],
  invert: ['反转高度', false],
  strength: ['凹凸强度', 0, 12, 0.1, 4.5],
  detail: ['细节保留', 0, 100, 1, 65],
  flipY: ['翻转绿通道', false],
  threshold: ['亮度阈值', 0, 100, 1, 48],
  gain: ['反射强度', 0, 3, 0.01, 1.2],
  tile: ['平铺边界', false],
};
export const presets = {
  general: ['通用材质', {}],
  stone: ['粗糙石材', { contrast: 1.6, strength: 6, detail: 80, threshold: 58, gain: 0.55 }],
  metal: ['抛光金属', { smooth: 2, contrast: 1.5, strength: 3.5, detail: 45, threshold: 24, gain: 1.85 }],
  fabric: ['细纹织物', { smooth: 0, contrast: 1.1, strength: 2, detail: 85, threshold: 65, gain: 0.35 }],
};
export const mapNames = ['height', 'normal', 'specular', 'engine2d'];
export const defaults = Object.fromEntries(Object.entries(controls).map(([k, v]) => [k, v.at(-1)]));

export function parameters(values = {}) {
  if (!values || typeof values !== 'object' || Array.isArray(values)) throw Error('需要材质参数对象');
  for (const [key, value] of Object.entries(values)) {
    if (!Object.hasOwn(controls, key)) throw Error('未知参数 ' + key);
    const [label, min, max, step] = controls[key];
    if (
      typeof min === 'boolean'
        ? typeof value !== 'boolean'
        : !Number.isFinite(value) || value < min || value > max || (step === 1 && !Number.isInteger(value))
    ) {
      throw Error(label + ' 参数无效');
    }
  }
  return { ...defaults, ...values };
}

export function checkSize(w, h) {
  if (
    !Number.isInteger(w) ||
    !Number.isInteger(h) ||
    w < 1 ||
    h < 1 ||
    w > 8192 ||
    h > 8192 ||
    w * h > 4096 ** 2
  ) {
    throw Error('图片边长须在 1–8192 像素之间，总像素不超过 4096 × 4096');
  }
}

const clamp = (x) => Math.max(0, Math.min(1, x));
const edge = (x, n, tile) => (tile ? ((x % n) + n) % n : Math.min(n - 1, Math.max(0, x)));

// Separable running sums. Weight by coverage so transparent padding never
// behaves like a black border. Each pass costs O(pixels), even at large radii.
function blur(src, dst, temp, pixels, w, h, r, tile) {
  if (!r) {
    dst.set(src);
    return;
  }
  for (let y = 0; y < h; y++) {
    const row = y * w;
    let sum = 0,
      weight = 0;
    const add = (x, sign) => {
      const i = row + edge(x, w, tile);
      const a = sign * pixels[i * 4 + 3];
      sum += a * src[i];
      weight += a;
    };
    for (let x = -r; x <= r; x++) add(x, 1);
    for (let x = 0; x < w; x++) {
      temp[row + x] = weight ? sum / weight : 0;
      add(x - r, -1);
      add(x + r + 1, 1);
    }
  }
  for (let x = 0; x < w; x++) {
    let sum = 0,
      weight = 0;
    const add = (y, sign) => {
      const i = edge(y, h, tile) * w + x;
      const a = sign * pixels[i * 4 + 3];
      sum += a * temp[i];
      weight += a;
    };
    for (let y = -r; y <= r; y++) add(y, 1);
    for (let y = 0; y < h; y++) {
      dst[y * w + x] = weight ? sum / weight : 0;
      add(y - r, -1);
      add(y + r + 1, 1);
    }
  }
}

export function bake({ width, height, data }, settings, scale = 1) {
  checkSize(width, height);
  const n = width * height;
  if (data?.length !== n * 4 || data.BYTES_PER_ELEMENT !== 1) throw Error('需要 8 位 RGBA 数据');
  const p = parameters(settings);
  const raw = new Float32Array(n),
    fine = new Float32Array(n);
  const broad = new Float32Array(n),
    temp = new Float32Array(n);
  const spec = new Uint8Array(n);
  const cut = p.threshold / 100;
  for (let i = 0, j = 0; i < n; i++, j += 4) {
    const l = (0.299 * data[j] + 0.587 * data[j + 1] + 0.114 * data[j + 2]) / 255;
    raw[i] = clamp(0.5 + (l - 0.5) * p.contrast * (p.invert ? -1 : 1));
    // Smooth threshold for highlights. Independent of relief and inversion.
    const s = clamp((l - cut) / Math.max(0.001, 1 - cut));
    spec[i] = Math.round(255 * clamp(s * s * (3 - 2 * s) * p.gain));
  }
  const smooth = Math.round(p.smooth * scale);
  blur(raw, fine, temp, data, width, height, smooth, p.tile);
  blur(
    raw,
    broad,
    temp,
    data,
    width,
    height,
    Math.max(smooth + 1, Math.round((p.smooth + 3) * scale)),
    p.tile,
  );
  const mix = p.detail / 100;
  for (let i = 0; i < n; i++) raw[i] = fine[i] * mix + broad[i] * (1 - mix);

  // Central differences, using the local height at transparent neighbours.
  const normals = new Uint8Array(n * 3);
  const zScale = p.strength * scale;
  const sample = (i, center) => center + ((raw[i] - center) * data[i * 4 + 3]) / 255;
  for (let y = 0, i = 0; y < height; y++) {
    const up = edge(y - 1, height, p.tile) * width;
    const down = edge(y + 1, height, p.tile) * width;
    for (let x = 0; x < width; x++, i++) {
      const row = y * width,
        v = raw[i];
      const dx =
        (sample(row + edge(x - 1, width, p.tile), v) - sample(row + edge(x + 1, width, p.tile), v)) * zScale;
      const dy = (sample(up + x, v) - sample(down + x, v)) * zScale;
      const inv = 127.5 / Math.sqrt(1 + dx * dx + dy * dy);
      normals[3 * i] = Math.round(127.5 + dx * inv);
      normals[3 * i + 1] = Math.round(127.5 + dy * inv);
      normals[3 * i + 2] = Math.round(127.5 + inv);
    }
  }
  // Materialize one map at a time so exporting large images avoids keeping
  // four expanded RGBA arrays alongside the intermediate float buffers.
  return function map(name) {
    if (!mapNames.includes(name)) throw Error('未知贴图 ' + name);
    const out = new Uint8ClampedArray(n * 4);
    const packed = name === 'engine2d';
    for (let i = 0, j = 0; i < n; i++, j += 4) {
      if (!data[j + 3]) continue;
      if (packed || name === 'normal') {
        out[j] = normals[3 * i];
        const g = normals[3 * i + 1];
        out[j + 1] = !packed && p.flipY ? 255 - g : g;
        out[j + 2] = packed ? spec[i] : normals[3 * i + 2];
      } else {
        out[j] = out[j + 1] = out[j + 2] = name === 'height' ? Math.round(raw[i] * 255) : spec[i];
      }
      out[j + 3] = data[j + 3];
    }
    return out;
  };
}
