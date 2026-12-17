import { execFileSync } from 'node:child_process';
import { appIcon } from './icon.mjs';
import { packager } from '@electron/packager';
import { cp, mkdir, mkdtemp, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import pkg from '../package.json' with { type: 'json' };

// The desktop renderer is self-contained. Exclude the CLI, Sharp, SDK and
// developer dependencies from the distributable.
const work = await mkdtemp(join(tmpdir(), 'material2d-app-'));
const staging = join(work, 'app');
try {
  await mkdir(staging);
  const { name, productName, main, version } = pkg;
  await mkdir(join(staging, 'electron'));
  await cp(main, join(staging, main));
  await cp('dist', join(staging, 'dist'), { recursive: true });
  await writeFile(join(staging, 'package.json'), JSON.stringify({ name, productName, main, version }));
  const paths = await packager({
    icon: await appIcon(work),
    dir: staging,
    out: resolve('release'),
    name: productName,
    appBundleId: 'com.sakuragame.material2d',
    electronVersion: pkg.devDependencies.electron,
    asar: true,
    overwrite: true,
    prune: false,
    protocols: [{ name: 'Material2D', schemes: ['material2d'] }],
  });
  if (process.platform === 'darwin') {
    for (const path of paths) {
      const app = join(path, productName + '.app');
      execFileSync('codesign', ['--force', '--deep', '--sign', '-', app]);
      execFileSync('codesign', ['--verify', '--deep', '--strict', app]);
    }
  }
  console.log(paths.join('\n'));
} finally {
  await rm(work, { recursive: true });
}
