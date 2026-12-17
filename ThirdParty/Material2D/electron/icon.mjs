import { execFileSync } from 'node:child_process';
import { mkdir, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import sharp from 'sharp';

// Convert the web editor's vector mark into the host platform's app icon.
export async function appIcon(dir) {
  const png = (size) => sharp('public/mark.svg', { density: 2048 }).resize(size, size).png();
  if (process.platform === 'darwin') {
    const iconset = join(dir, 'Material2D.iconset');
    const path = join(dir, 'Material2D.icns');
    await mkdir(iconset);
    for (const size of [16, 32, 128, 256, 512]) {
      const name = join(iconset, 'icon_' + size + 'x' + size);
      await png(size).toFile(name + '.png');
      await png(2 * size).toFile(name + '@2x.png');
    }
    execFileSync('iconutil', ['-c', 'icns', iconset, '-o', path]);
    return path;
  }
  if (process.platform === 'win32') {
    // One 256x256 PNG. ICO uses zero for a 256-pixel dimension.
    const bytes = await png(256).toBuffer();
    const header = Buffer.from([0, 0, 1, 0, 1, 0, 0, 0, 0, 0, 1, 0, 32, 0, 0, 0, 0, 0, 22, 0, 0, 0]);
    header.writeUInt32LE(bytes.length, 14);
    const path = join(dir, 'Material2D.ico');
    await writeFile(path, Buffer.concat([header, bytes]));
    return path;
  }
}
