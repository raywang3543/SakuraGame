import { spawn } from 'node:child_process';
import { readdirSync, statSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

process.chdir(fileURLToPath(new URL('..', import.meta.url)));
const args = process.argv.slice(2);
if (args.includes('--help') || args.includes('-h')) {
  console.log('Material2D [--dev] [material2d://app/#material=…]');
  process.exit(0);
}
if (args[0] === '--dev') {
  args.shift();
  process.env.ELECTRON_DEV_URL ??= 'http://127.0.0.1:5176';
}
if (!process.env.ELECTRON_DEV_URL) {
  const built = statSync('dist/index.html', { throwIfNoEntry: false });
  const inputs = ['index.html', 'vite.config.js', 'package-lock.json'];
  for (const dir of ['src', 'public']) {
    inputs.push(dir, ...readdirSync(dir, { recursive: true }).map((path) => dir + '/' + path));
  }
  if (!built || inputs.some((path) => statSync(path).mtimeMs > built.mtimeMs)) {
    const { build } = await import('vite');
    await build();
  }
}
const { default: electron } = await import('electron');
const child = spawn(electron, ['.', ...args], { stdio: 'inherit' });
for (const signal of ['SIGTERM', 'SIGINT']) process.on(signal, () => child.kill(signal));
child.on('exit', (code, signal) => {
  process.exitCode = code ?? (signal === 'SIGINT' ? 130 : 1);
});
