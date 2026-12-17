const { app, BrowserWindow, clipboard, Menu, protocol, session } = require('electron');
const { readFile, realpath } = require('node:fs/promises');
const { extname, join, sep } = require('node:path');

app.setName('Material2D');
const root = join(__dirname, '..', 'dist');
const home = 'material2d://app/';
const dev = !app.isPackaged && process.env.ELECTRON_DEV_URL;
const types = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.webp': 'image/webp',
};
const policy = [
  "default-src 'self'",
  "script-src 'self'",
  "worker-src 'self'",
  "style-src 'self' 'unsafe-inline'",
  "img-src 'self' blob: data:",
  "connect-src 'self'",
  "object-src 'none'",
  "base-uri 'none'",
  "frame-ancestors 'none'",
].join('; ');

protocol.registerSchemesAsPrivileged([
  {
    scheme: 'material2d',
    privileges: { standard: true, secure: true, supportFetchAPI: true, corsEnabled: true },
  },
]);

async function serve(request) {
  if (!['GET', 'HEAD'].includes(request.method)) return new Response(null, { status: 405 });
  const url = new URL(request.url);
  if (url.host !== 'app' || url.username || url.password) return new Response(null, { status: 403 });
  const path = url.pathname === '/' ? '/index.html' : url.pathname;
  if (!/^\/(?:assets\/)?[\w.-]+$/.test(path) || !Object.hasOwn(types, extname(path)))
    return new Response(null, { status: 404 });
  try {
    const file = await realpath(join(root, path));
    if (!file.startsWith((await realpath(root)) + sep)) return new Response(null, { status: 403 });
    return new Response(request.method === 'HEAD' ? null : await readFile(file), {
      headers: {
        'Content-Type': types[extname(path)],
        'Content-Security-Policy': policy,
        'X-Content-Type-Options': 'nosniff',
      },
    });
  } catch {
    return new Response(null, { status: 404 });
  }
}

function editorLink(arg) {
  return typeof arg === 'string' && arg.length <= 1500100 && arg.startsWith(home + '#material=');
}

let win;
let pending = process.argv.find(editorLink);
function show(link) {
  if (link) pending = link;
  if (!app.isReady()) return;
  if (!win) {
    win = new BrowserWindow({
      title: 'Material2D',
      width: 1380,
      height: 900,
      minWidth: 860,
      minHeight: 640,
      backgroundColor: '#191a20',
      webPreferences: { contextIsolation: true, sandbox: true, nodeIntegration: false, webviewTag: false },
    });
    win.on('closed', () => {
      win = undefined;
    });
    win.webContents.setWindowOpenHandler(() => ({ action: 'deny' }));
    win.webContents.on('will-navigate', (event) => event.preventDefault());
    win.webContents.on('will-attach-webview', (event) => event.preventDefault());
  }
  // Only the renderer interprets material data. It never receives file access.
  const target = pending ?? (win.webContents.getURL() ? null : dev || home);
  pending = undefined;
  if (target)
    void win.loadURL(target).catch((err) => {
      if (err.code !== 'ERR_ABORTED') console.error('打开编辑器失败', err);
    });
  if (win.isMinimized()) win.restore();
  win.focus();
}

function menu() {
  const mac = process.platform === 'darwin';
  return Menu.buildFromTemplate([
    ...(mac ? [{ role: 'appMenu' }] : []),
    {
      label: '文件',
      submenu: [
        {
          label: '打开图片…',
          accelerator: 'CmdOrCtrl+O',
          click: () => win?.webContents.executeJavaScript("document.getElementById('open').click()", true),
        },
        {
          label: '导出全部贴图…',
          accelerator: 'CmdOrCtrl+Shift+S',
          click: () =>
            win?.webContents.executeJavaScript("document.querySelector('[data-export=all]').click()", true),
        },
        {
          label: '打开剪贴板中的材质链接',
          click: () => {
            const text = clipboard.readText().trim();
            if (editorLink(text)) show(text);
            else
              require('electron').dialog.showErrorBox(
                '材质链接无效',
                '请复制 material2d://app/ 开头的材质链接。',
              );
          },
        },
        { type: 'separator' },
        { role: mac ? 'close' : 'quit' },
      ],
    },
    { role: 'editMenu', label: '编辑' },
    { role: 'viewMenu', label: '显示' },
    { role: 'windowMenu', label: '窗口' },
  ]);
}

if (!app.requestSingleInstanceLock()) {
  app.quit();
} else {
  app.on('second-instance', (_event, argv) => show(argv.find(editorLink)));
  app.on('open-url', (event, url) => {
    event.preventDefault();
    if (editorLink(url)) show(url);
  });
  app.on('window-all-closed', () => {
    if (process.platform !== 'darwin') app.quit();
  });
  app
    .whenReady()
    .then(() => {
      if (dev && !/^http:\/\/(?:localhost|127\.0\.0\.1):\d+\/?$/.test(dev))
        throw Error('开发服务仅支持本机 HTTP 地址');
      protocol.handle('material2d', serve);
      session.defaultSession.setPermissionRequestHandler((_wc, _permission, callback) => callback(false));
      session.defaultSession.setPermissionCheckHandler(() => false);
      Menu.setApplicationMenu(menu());
      app.on('activate', () => show());
      show();
    })
    .catch((err) => {
      console.error(err);
      app.exit(1);
    });
}
