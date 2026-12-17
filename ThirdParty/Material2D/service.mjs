import { execSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { ensureBuild, host, previewPort } from './web.mjs';

const [arg, ...extra] = process.argv.slice(2);
if (arg === '-h' || arg === '--help') {
  console.log(`Material2D  start-service [port]  (default: ${previewPort})`);
  process.exit(0);
}
const port = Number(arg ?? previewPort);
if (extra.length || (arg !== undefined && !/^[1-9]\d{0,4}$/.test(arg)) || port > 65535) {
  console.error('请提供一个 1 到 65535 之间的端口号。');
  process.exit(2);
}
if (Number(process.versions.node.split('.')[0]) < 24) {
  console.error('Material2D 需要 Node.js 24 或更高版本及 npm。');
  process.exit(1);
}

process.chdir(import.meta.dirname);
const url = `http://${host}:${port}/`;
const response = await fetch(url, {
  method: 'HEAD',
  redirect: 'manual',
  signal: AbortSignal.timeout(1500),
}).catch(() => null);
if (response?.ok && response.headers.get('X-SakuraGame-Tool') === 'Material2D') {
  console.log('Material2D 已在运行 ' + url);
  process.exit(0);
}
if (response) {
  console.error(`端口 ${port} 已被其他服务占用，请指定其他端口。`);
  process.exit(1);
}

try {
  if (!existsSync('node_modules/vite/package.json')) {
    execSync('npm ci --include=dev', { stdio: 'inherit' });
  }
  await ensureBuild();
  const { preview } = await import('vite');
  const server = await preview({ preview: { port, strictPort: true } });
  server.printUrls();
} catch (error) {
  console.error('Material2D 启动失败', error.message);
  process.exitCode = 1;
}
