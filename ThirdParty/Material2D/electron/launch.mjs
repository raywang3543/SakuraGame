import { spawn } from 'node:child_process';
import { devPort, host, ensureBuild } from '../web.mjs';
import { fileURLToPath } from 'node:url';

process.chdir(fileURLToPath(new URL('..', import.meta.url)));
const args = process.argv.slice(2);
if (args.includes('--help') || args.includes('-h')) {
  console.log('Material2D [--dev] [material2d://app/#material=…]');
  process.exit(0);
}
if (args[0] === '--dev') {
  args.shift();
  process.env.ELECTRON_DEV_URL ??= `http://${host}:${devPort}`;
}
if (!process.env.ELECTRON_DEV_URL) await ensureBuild();
const { default: electron } = await import('electron');
const child = spawn(electron, ['.', ...args], { stdio: 'inherit' });
for (const signal of ['SIGTERM', 'SIGINT']) process.on(signal, () => child.kill(signal));
child.on('exit', (code, signal) => {
  process.exitCode = code ?? (signal === 'SIGINT' ? 130 : 1);
});
