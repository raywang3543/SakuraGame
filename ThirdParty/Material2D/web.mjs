import { readdirSync, statSync } from 'node:fs';

// The dev client, Vite and MCP links must agree even when Vite isn't installed.
export const host = '127.0.0.1';
export const devPort = 7009;
export const previewPort = 7010;

export async function ensureBuild() {
  const built = statSync('dist/index.html', { throwIfNoEntry: false });
  const inputs = ['index.html', 'vite.config.js', 'web.mjs', 'package-lock.json'];
  for (const dir of ['src', 'public']) {
    inputs.push(dir, ...readdirSync(dir, { recursive: true }).map((path) => dir + '/' + path));
  }
  if (!built?.size || inputs.some((path) => statSync(path).mtimeMs > built.mtimeMs)) {
    const { build } = await import('vite');
    await build();
  }
}
