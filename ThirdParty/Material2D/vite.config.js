import { defineConfig } from 'vite';
import { host, devPort, previewPort } from './web.mjs';

export default defineConfig({
  base: './',
  worker: { format: 'es' },
  server: { host, port: devPort, strictPort: true, fs: { strict: true } },
  preview: {
    host,
    port: previewPort,
    strictPort: true,
    headers: { 'X-SakuraGame-Tool': 'Material2D' },
  },
});
