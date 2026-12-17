import { renderer, initialLight } from './light.js';

const $ = (id) => document.getElementById(id);
const stage = $('stage'),
  surface = $('surface'),
  view = $('view');
const lit = $('lit'),
  map = $('map'),
  base = $('base');
let painter = renderer(lit);
export const light = { ...initialLight };
export const useSmallPreview = painter.label !== 'WebGL 2';
$('backend').textContent = painter.label;

const titles = {
  lit: '光照预览',
  base: '原图',
  height: '高度图',
  normal: '法线贴图',
  specular: '镜面反射',
};
const thumbs = {};
for (const [key, title] of Object.entries(titles)) {
  const button = document.createElement('button');
  button.innerHTML = '<canvas width="320" height="140"></canvas><span>' + title + '</span>';
  thumbs[key] = button.firstChild;
  button.onclick = () => select(key);
  document.querySelector('.strip').append(button);
}

let current = 'lit',
  width,
  height,
  zoom,
  x = 0,
  y = 0,
  split = 0.5;
let source,
  maps,
  drag,
  pan = false,
  compare = false,
  moving = false,
  showMarker = true;
let raf,
  lastThumb = 0,
  angle = 0,
  lastFrame;
const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
const press = (id, value) => $(id).setAttribute('aria-pressed', value);

function thumbnail(key, from) {
  const dest = thumbs[key];
  const scale = Math.max(dest.width / from.width, dest.height / from.height);
  const w = from.width * scale,
    h = from.height * scale;
  const ctx = dest.getContext('2d');
  ctx.clearRect(0, 0, dest.width, dest.height);
  ctx.drawImage(from, (dest.width - w) / 2, (dest.height - h) / 2, w, h);
}

function draw(now) {
  raf = 0;
  if (!maps) return;
  if (moving) {
    angle += Math.min(now - (lastFrame ?? now), 80) * 0.0008;
    lastFrame = now;
    light.x = 0.5 + 0.32 * Math.cos(angle);
    light.y = 0.5 + 0.34 * Math.sin(angle);
    refresh();
  }
  painter.draw(light);
  $('light').style.left = light.x * 100 + '%';
  $('light').style.top = light.y * 100 + '%';
  $('light').style.setProperty('--tint', light.color);
  if ((!moving && !drag) || now - lastThumb > 120) {
    thumbnail('lit', lit);
    lastThumb = now;
  }
}
export function refresh() {
  if (!raf) raf = requestAnimationFrame(draw);
}

function display() {
  const lighting = current === 'lit';
  lit.hidden = !lighting;
  map.hidden = lighting || current === 'base';
  base.hidden = !compare && current !== 'base';
  base.style.clipPath = compare ? 'inset(0 ' + (100 - split * 100) + '% 0 0)' : '';
  $('split').hidden = !compare;
  $('split').style.left = split * 100 + '%';
  $('light').hidden = !lighting || !showMarker;
  $('orbit').hidden = $('marker').hidden = !lighting;
  document.querySelector('#lightbar .divider').hidden = !lighting;
  $('compare').disabled = current === 'base';
  press('compare', compare);
  $('hint').textContent =
    (compare ? '拖动分界线' : lighting ? '拖动光源' : '拖动画布') + ' · 滚轮缩放 · 空格平移';
  stage.classList.toggle('panning', pan || current !== 'lit');
}

export function select(key) {
  current = key;
  if (key === 'base') compare = false;
  if (key !== 'lit') orbit(false);
  for (const [name, thumb] of Object.entries(thumbs)) {
    thumb.parentElement.setAttribute('aria-pressed', key === name);
  }
  if (maps && maps[key]) map.getContext('2d').putImageData(maps[key], 0, 0);
  display();
  if (key === 'lit') refresh();
}

export function setSource(data) {
  source = data.preview;
  width = data.width;
  height = data.height;
  maps = null;
  orbit(false);
  Object.assign(light, { x: initialLight.x, y: initialLight.y });
  for (const c of [lit, map, base]) {
    c.width = source.width;
    c.height = source.height;
  }
  base.getContext('2d').putImageData(source, 0, 0);
  thumbnail('base', base);
  painter.upload(0, source);
  compare = false;
  split = 0.5;
  fit();
  select('lit');
}

export function setMaps(arrays) {
  maps = {};
  for (const [key, pixels] of Object.entries(arrays)) {
    const image = new ImageData(pixels, source.width, source.height);
    maps[key] = image;
    if (key !== 'engine2d') {
      map.getContext('2d').putImageData(image, 0, 0);
      thumbnail(key, map);
    }
  }
  painter.upload(1, maps.engine2d);
  if (maps[current]) map.getContext('2d').putImageData(maps[current], 0, 0);
  surface.style.visibility = 'visible';
  refresh();
}

lit.addEventListener('webglcontextlost', (e) => e.preventDefault());
lit.addEventListener('webglcontextrestored', () => {
  painter = renderer(lit);
  if (source) painter.upload(0, source);
  if (maps) painter.upload(1, maps.engine2d);
  refresh();
});

function transform() {
  const w = width * zoom,
    h = height * zoom;
  x = clamp(x, 32 - w, view.clientWidth - 32);
  y = clamp(y, 32 - h, view.clientHeight - 32);
  Object.assign(surface.style, {
    width: w + 'px',
    height: h + 'px',
    transform: 'translate(' + x + 'px,' + y + 'px)',
  });
  $('zoom').textContent = Math.round(zoom * 100) + '%';
}
function fit() {
  if (!width) return;
  const gap = view.clientWidth < 640 ? 12 : 28;
  zoom = Math.min((view.clientWidth - 2 * gap) / width, (view.clientHeight - gap - 6) / height, 10);
  x = (view.clientWidth - width * zoom) / 2;
  y = (view.clientHeight - height * zoom) / 2 + 6;
  transform();
}
function magnify(factor, cx = view.clientWidth / 2, cy = view.clientHeight / 2) {
  if (!width) return;
  const next = clamp(zoom * factor, 0.01, 32);
  x = cx - ((cx - x) * next) / zoom;
  y = cy - ((cy - y) * next) / zoom;
  zoom = next;
  transform();
}
new ResizeObserver(fit).observe(view);
$('fit').onclick = fit;
$('plus').onclick = () => magnify(1.25);
$('minus').onclick = () => magnify(0.8);
$('zoom').onclick = () => magnify(1 / zoom);
$('fullscreen').onclick = () =>
  document.fullscreenElement ? document.exitFullscreen() : $('editor').requestFullscreen();
if (!document.fullscreenEnabled) $('fullscreen').hidden = true;
view.addEventListener(
  'wheel',
  (e) => {
    e.preventDefault();
    const rect = view.getBoundingClientRect();
    magnify(Math.exp(-e.deltaY * 0.002), e.clientX - rect.left, e.clientY - rect.top);
  },
  { passive: false },
);

export function orbit(on) {
  moving = on;
  lastFrame = undefined;
  angle = Math.atan2(light.y - 0.5, light.x - 0.5);
  press('orbit', on);
  $('orbit').querySelector('span').textContent = on ? '暂停环绕' : '自动环绕';
  refresh();
}
$('orbit').onclick = () => orbit(!moving);
$('compare').onclick = () => {
  if (!compare && width) split = clamp((view.clientWidth / 2 - x) / (width * zoom), 0.04, 0.96);
  compare = !compare;
  display();
};
$('marker').onclick = () => {
  showMarker = !showMarker;
  press('marker', showMarker);
  display();
};
$('move').onclick = () => {
  pan = !pan;
  press('move', pan);
  display();
};
let space = false;
window.addEventListener('keydown', (e) => {
  if (e.code === 'Space' && (e.target === document.body || e.target === view)) {
    e.preventDefault();
    space = true;
    stage.classList.add('panning');
  }
});
window.addEventListener('keyup', (e) => {
  if (e.code === 'Space') {
    space = false;
    display();
  }
});
window.addEventListener('blur', () => {
  space = false;
  drag = null;
  display();
});
view.onpointerdown = (e) => {
  if (!maps || e.button > 1 || drag) return;
  const mode = e.target.closest('#split')
    ? 'split'
    : pan || space || e.button === 1 || current !== 'lit' || e.target === view
      ? 'pan'
      : 'light';
  if (mode === 'light') orbit(false);
  view.focus({ preventScroll: true });
  drag = { mode, id: e.pointerId, x: e.clientX - x, y: e.clientY - y };
  view.setPointerCapture(e.pointerId);
  view.onpointermove(e);
};
view.onpointermove = (e) => {
  if (!drag || drag.id !== e.pointerId) return;
  if (drag.mode === 'pan') {
    x = e.clientX - drag.x;
    y = e.clientY - drag.y;
    transform();
    return;
  }
  const box = surface.getBoundingClientRect();
  const u = clamp((e.clientX - box.left) / box.width, 0, 1);
  if (drag.mode === 'split') {
    split = clamp(u, 0.015, 0.985);
    display();
  } else {
    light.x = u;
    light.y = clamp((e.clientY - box.top) / box.height, 0, 1);
    refresh();
  }
};
view.onlostpointercapture = () => {
  drag = null;
  refresh();
};
select('lit');
