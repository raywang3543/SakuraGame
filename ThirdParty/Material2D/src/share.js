import { parameters } from './maps.js';
import { initialLight, lightControls } from './light.js';

export const maxLinkBytes = 1024 ** 2;

// The fragment contains only values and optional embedded image bytes. Never
// fetch a URL or resolve a filesystem path supplied by a shared link.
export function sharedFragment(params, light, image) {
  const fields = new URLSearchParams({ material: JSON.stringify({ params, light }) });
  if (image) fields.set('image', image);
  return '#' + fields.toString();
}

export function readFragment(hash) {
  if (!hash.startsWith('#material=')) return;
  if (hash.length > 1500000) throw Error('材质链接过长');
  const fields = new URLSearchParams(hash.slice(1));
  const { params, light } = JSON.parse(fields.get('material'));
  if (!params || !light || typeof light !== 'object' || Array.isArray(light)) throw Error('材质链接无效');
  for (const [key, value] of Object.entries(light)) {
    if (key === 'color') {
      if (typeof value !== 'string' || !/^#[0-9a-f]{6}$/i.test(value)) throw Error('光源颜色无效');
      continue;
    }
    const range = key === 'x' || key === 'y' ? [key, 0, 1] : lightControls[key];
    if (!Array.isArray(range) || !Number.isFinite(value) || value < range[1] || value > range[2])
      throw Error('光照参数无效');
  }
  const state = { params: parameters(params), light: { ...initialLight, ...light } };
  const image = fields.get('image');
  if (image === 'court') return { ...state, example: image };
  if (image) {
    const [ext, encoded, extra] = image.split('.');
    if (extra !== undefined || !['jpeg', 'png', 'webp', 'avif'].includes(ext) || !encoded)
      throw Error('图片格式无效');
    const bytes = Uint8Array.from(atob(encoded.replaceAll('-', '+').replaceAll('_', '/')), (c) =>
      c.charCodeAt(0),
    );
    if (bytes.length > maxLinkBytes) throw Error('图片过大');
    state.file = new File([bytes], 'shared.' + ext, { type: 'image/' + ext });
  }
  return state;
}
