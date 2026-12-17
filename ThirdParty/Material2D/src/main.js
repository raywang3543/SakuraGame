import {
  createIcons,
  FolderOpen,
  Download,
  ChevronDown,
  Archive,
  FileImage,
  Columns2,
  Minus,
  Plus,
  Scan,
  Maximize,
  Sun,
  ChevronsLeftRight,
  Play,
  Crosshair,
  Hand,
  ImageUp,
  SlidersHorizontal,
  Box,
  RotateCcw,
  Mouse,
  Layers,
  Mountain,
  Sparkles,
  Lightbulb,
  Blend,
  Repeat2,
  FileInput,
} from 'lucide';
import { readFragment } from './share.js';
import { defaults, presets, controls, parameters } from './maps.js';
import { lightControls, initialLight } from './light.js';
import { setSource, setMaps, light, select, refresh, orbit, useSmallPreview } from './view.js';

const $ = (id) => document.getElementById(id);
const worker = new Worker(new URL('./worker.js', import.meta.url), { type: 'module' });
const params = { ...defaults };
let activePreset = 'general',
  filename,
  ready = false,
  busy = false,
  queued = false,
  timer;
const readers = [];
const preset = $('preset');

function tell(message) {
  $('toast').textContent = message;
  $('toast').hidden = false;
  clearTimeout(timer);
  timer = setTimeout(() => {
    $('toast').hidden = true;
  }, 4000);
}

function sync() {
  readers.forEach((read) => read());
}

function group(parent, icon, title, keys, isLight = false) {
  const div = document.createElement('section');
  div.className = 'group';
  div.innerHTML = '<h2><i data-lucide="' + icon + '"></i>' + title + '</h2>';
  parent.append(div);
  const obj = isLight ? light : params;
  for (const key of keys) {
    const [label, min, max, step] = (isLight ? lightControls : controls)[key];
    const row = document.createElement('div');
    const change = (value) => {
      obj[key] = value;
      if (isLight) {
        select('lit');
        refresh();
      } else {
        preset.value = 'custom';
        update();
      }
    };
    if (typeof min === 'boolean') {
      row.className = 'toggle';
      row.innerHTML =
        '<label for="' + key + '">' + label + '</label><input type="checkbox" id="' + key + '">';
      const input = row.lastChild;
      input.onchange = () => {
        change(input.checked);
      };
      readers.push(() => {
        input.checked = obj[key];
      });
      if (key === 'flipY') row.title = '仅翻转标准法线贴图的绿色通道。engine2d 合并贴图始终使用向下的 Y 轴。';
      if (key === 'tile') row.title = '从相对边界采样，适用于可重复平铺的原图。';
    } else {
      row.className = 'control';
      row.innerHTML =
        '<label for="' + key + '">' + label + '</label><input type="range"><input type="number">';
      const range = row.children[1],
        number = row.children[2];
      range.id = key;
      const units = { detail: '%', threshold: '%', smooth: 'px', height: '%', radius: '%' };
      if (units[key]) {
        row.title =
          key === 'height' || key === 'radius'
            ? '相对图片长边的百分比'
            : key === 'smooth'
              ? '原图像素'
              : '百分比';
        row.firstChild.textContent += ' (' + units[key] + ')';
      }
      number.setAttribute('aria-label', label + '数值');
      for (const input of [range, number]) Object.assign(input, { min, max, step });
      const read = () => {
        const value = obj[key];
        range.value = value;
        number.value = value.toFixed(step === 1 ? 0 : step === 0.1 ? 1 : 2);
        range.style.setProperty('--amount', (100 * (value - min)) / (max - min) + '%');
      };
      range.oninput = () => {
        change(+range.value);
        read();
      };
      number.onchange = () => {
        const v = number.valueAsNumber;
        if (Number.isFinite(v)) change(+Math.max(min, Math.min(max, Math.round(v / step) * step)).toFixed(2));
        read();
      };
      number.onkeydown = (e) => {
        if (e.key === 'Enter') number.blur();
      };
      readers.push(read);
    }
    div.append(row);
  }
  return div;
}

for (const [id, [label]] of Object.entries(presets)) preset.add(new Option(label, id));
const custom = new Option('自定义材质', 'custom');
custom.disabled = true;
preset.add(custom);
function applyPreset(id) {
  activePreset = id;
  preset.value = id;
  Object.assign(params, parameters(presets[id][1]));
  sync();
  update();
}
async function loadConfig(file) {
  if (!file || document.body.classList.contains('busy')) return;
  try {
    if (file.size > 65536) throw Error('参数文件过大');
    const settings = parameters(JSON.parse(await file.text()));
    if (document.body.classList.contains('busy')) return;
    Object.assign(params, settings);
    preset.value = 'custom';
    activePreset = 'general';
    sync();
    update();
    tell('已载入材质参数');
  } catch (error) {
    tell(error instanceof SyntaxError ? '请选择有效的 JSON 参数文件' : error.message);
  }
}
$('loadConfig').onclick = () => $('config').click();
$('config').onchange = (e) => {
  loadConfig(e.target.files[0]);
  e.target.value = '';
};
preset.onchange = () => applyPreset(preset.value);
$('reset').onclick = () => applyPreset(activePreset);
group($('groups'), 'mountain', '高度图', ['contrast', 'smooth', 'invert']);
group($('groups'), 'layers', '法线贴图', ['strength', 'detail', 'flipY']);
group($('groups'), 'sparkles', '镜面反射', ['threshold', 'gain']);
group($('groups'), 'repeat-2', '纹理采样', ['tile']);
const lamp = group($('lights'), 'lightbulb', '点光源', ['power', 'height', 'radius', 'ambient'], true);
lamp.insertAdjacentHTML(
  'beforeend',
  '<div class="color"><label for="color">光源颜色</label><code></code><input id="color" type="color"></div>',
);
$('color').oninput = (e) => {
  light.color = e.target.value;
  sync();
  select('lit');
};
readers.push(() => {
  $('color').value = light.color;
  lamp.querySelector('code').textContent = light.color.toUpperCase();
});
group($('lights'), 'blend', '镜面高光', ['gloss', 'shininess'], true);
$('resetLight').onclick = () => {
  Object.assign(light, initialLight);
  orbit(false);
  sync();
  select('lit');
};
for (const id of ['lighting', 'material']) {
  $(id + 'Tab').onclick = () => {
    for (const other of ['lighting', 'material']) {
      $(other).hidden = id !== other;
      $(other + 'Tab').setAttribute('aria-pressed', id === other);
    }
    if (id === 'lighting') select('lit');
    document.querySelector('.scroll').scrollTop = 0;
  };
}
sync();
createIcons({
  icons: {
    FolderOpen,
    Download,
    ChevronDown,
    Archive,
    FileImage,
    Columns2,
    Minus,
    Plus,
    Scan,
    Maximize,
    Sun,
    ChevronsLeftRight,
    Play,
    Crosshair,
    Hand,
    ImageUp,
    SlidersHorizontal,
    Box,
    RotateCcw,
    Mouse,
    Layers,
    Mountain,
    Sparkles,
    Lightbulb,
    Blend,
    Repeat2,
    FileInput,
  },
});

function state(text, lock = false) {
  $('status').textContent = text;
  document.body.classList.toggle('busy', lock);
  $('export').disabled = lock || !ready;
  $('open').disabled = lock;
  document.querySelector('aside').inert = lock;
}
function update() {
  if (!filename) return;
  // Coalesce slider events. At most one running job and one pending snapshot.
  if (busy) {
    queued = true;
    return;
  }
  busy = true;
  $('status').textContent = '正在生成贴图';
  $('export').disabled = true;
  worker.postMessage({ type: 'bake', params });
}
let opening;
function open(file) {
  if (!file || opening || document.body.classList.contains('busy')) return;
  if (/\.json$/i.test(file.name)) return loadConfig(file);
  if (!/^image\/(jpeg|png|webp|avif|bmp)$/.test(file.type)) {
    tell('请选择 PNG、JPEG、WebP、AVIF 或 BMP 图片');
    return;
  }
  opening = file.name;
  queued = false;
  state('正在读取图片', true);
  worker.postMessage({ type: 'open', file, small: useSmallPreview });
}
function failure(message) {
  busy = queued = false;
  opening = null;
  openingSettings = null;
  state(ready ? '已就绪' : '请打开图片');
  tell(message);
  processLink();
}
worker.onerror = (e) => failure(e.message || '处理失败，请重新打开图片');
worker.onmessage = ({ data }) => {
  if (data.type === 'error') return failure(data.message);
  if (data.type === 'opened') {
    filename = opening;
    opening = null;
    ready = false;
    $('filename').textContent = filename;
    $('filename').title = filename;
    $('dimensions').textContent = data.width + ' × ' + data.height;
    $('resolution').textContent =
      data.width === data.preview.width && data.height === data.preview.height
        ? ''
        : '预览 ' + data.preview.width + ' × ' + data.preview.height;
    setSource(data);
    if (openingSettings) {
      applySharedSettings(openingSettings);
      openingSettings = null;
    }
    update();
  } else if (data.type === 'maps') {
    busy = false;
    if (opening) return;
    setMaps(data.maps);
    if (queued) {
      queued = false;
      update();
      return;
    }
    ready = true;
    state('已就绪');
    processLink();
  } else if (data.type === 'file') {
    const a = document.createElement('a');
    a.href = URL.createObjectURL(
      new Blob([data.bytes], {
        type: data.name.endsWith('.zip') ? 'application/zip' : 'image/png',
      }),
    );
    a.download = data.name;
    a.click();
    setTimeout(() => URL.revokeObjectURL(a.href), 30000);
    state('已就绪');
    processLink();
    tell('已生成 ' + data.name);
  }
};

$('file').onchange = (e) => {
  open(e.target.files[0]);
  e.target.value = '';
};
$('open').onclick = () => $('file').click();
const drop = document.querySelector('.drop');
window.ondragover = (e) => {
  e.preventDefault();
  drop.hidden = false;
};
window.ondragleave = (e) => {
  if (!e.relatedTarget) drop.hidden = true;
};
window.ondrop = (e) => {
  e.preventDefault();
  drop.hidden = true;
  open(e.dataTransfer.files[0]);
};
window.onpaste = (e) => {
  if (e.clipboardData.files.length) open(e.clipboardData.files[0]);
};

function menu(on) {
  $('menu').hidden = !on;
  $('export').setAttribute('aria-expanded', on);
}
$('export').onclick = () => menu($('menu').hidden);
document.addEventListener('click', (e) => {
  if (!e.target.closest('#export')) menu(false);
});
document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') menu(false);
});
$('menu').onclick = (e) => {
  const which = e.target.closest('button')?.dataset.export;
  if (!which || busy || !ready || $('export').disabled) return;
  state('正在导出原尺寸贴图', true);
  const name = filename.replace(/\.[^.]+$/, '').replace(/[\\/:*?"<>|]/g, '_') || 'material';
  worker.postMessage({ type: 'export', name, params, which });
};

let nextLink, openingSettings;
function applySharedSettings(shared) {
  Object.assign(params, shared.params);
  Object.assign(light, shared.light);
  activePreset = 'general';
  preset.value = 'custom';
  orbit(false);
  select('lit');
  sync();
}

function processLink() {
  if (!nextLink || opening || busy || document.body.classList.contains('busy')) return;
  const shared = nextLink;
  nextLink = null;
  if (shared.file) {
    openingSettings = shared;
    open(shared.file);
  } else if (shared.example || !filename) {
    openExample(shared);
  } else {
    applySharedSettings(shared);
    update();
  }
}

async function openExample(shared) {
  state('正在读取示例图片', true);
  try {
    const response = await fetch('./court.webp');
    if (!response.ok) throw Error('未找到示例图片');
    const file = new File([await response.blob()], 'court.webp', { type: 'image/webp' });
    openingSettings = shared;
    state('正在读取图片');
    open(file);
  } catch (error) {
    failure(error.message);
  }
}

function receiveLink() {
  try {
    nextLink = readFragment(location.hash);
    processLink();
  } catch (err) {
    tell('无法载入材质链接，' + err.message);
  }
}
window.addEventListener('hashchange', receiveLink);
receiveLink();
if (!document.body.classList.contains('busy')) openExample();
