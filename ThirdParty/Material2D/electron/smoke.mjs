// Run separately from the headless tests because Electron needs a desktop.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, rm, readFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { _electron } from 'playwright-core';
import sharp from 'sharp';
import { editorLink } from '../mcp/core.js';

test(
  'isolated Electron, material links, worker preview and local PNG export',
  { timeout: 60000 },
  async (t) => {
    const dir = await mkdtemp(join(tmpdir(), 'material2d-ui-'));
    const errors = [];
    const input = await sharp({ create: { width: 64, height: 48, channels: 4, background: '#999988' } })
      .png()
      .toBuffer();
    const { url } = await editorLink({
      baseUrl: 'material2d://app/',
      base64: input.toString('base64'),
      preset: 'fabric',
      light: { height: 57, x: 0.7 },
    });
    const packed = process.env.MATERIAL2D_EXECUTABLE;
    const app = await _electron.launch({
      executablePath: packed,
      args: ['--user-data-dir=' + dir, ...(packed ? [] : [resolve('.')]), url],
      timeout: 20000,
    });
    t.after(async () => {
      await app.close();
      await rm(dir, { recursive: true, force: true, maxRetries: 3 });
    });
    const page = await app.firstWindow();
    page.setDefaultTimeout(10000);
    page.on('pageerror', (e) => errors.push(e.message));
    page.on('console', (msg) => {
      if (msg.type() === 'error') errors.push(msg.text());
    });
    try {
      await page.getByText('已就绪', { exact: true }).waitFor();
      assert.equal(await page.evaluate(() => typeof window.require), 'undefined');
      assert.equal(await page.locator('#filename').textContent(), 'shared.png');
      assert.equal(await page.locator('#strength').inputValue(), '2');
      assert.equal(await page.locator('#height').inputValue(), '57');
      assert.equal(await page.locator('#light').evaluate((el) => el.style.left), '70%');
      await page.getByRole('button', { name: '导出贴图' }).click();
      const dest = join(dir, 'export.png');
      await app.evaluate(({ session }, dest) => {
        session.defaultSession.once('will-download', (_event, item) => {
          item.setSavePath(dest);
          item.once('done', (_event, state) => {
            globalThis.exportResult = state;
          });
        });
      }, dest);
      await page.locator('[data-export="engine2d"]').click();
      const state = await app.evaluate(async () => {
        for (let i = 0; i < 100 && !globalThis.exportResult; i++)
          await new Promise((resolve) => setTimeout(resolve, 50));
        return globalThis.exportResult;
      });
      assert.equal(state, 'completed');
      const meta = await sharp(await readFile(dest)).metadata();
      assert.equal(meta.width, 64);
      assert.equal(meta.height, 48);
      const sample = await editorLink({ baseUrl: 'material2d://app/', example: 'court' });
      await app.evaluate(({ app }, url) => app.emit('open-url', { preventDefault() {} }, url), sample.url);
      await page.getByText('court.webp', { exact: true }).waitFor();
      await page.getByText('已就绪', { exact: true }).waitFor();
      // A second, settings-only link must retain the image and change the lamp.
      const next = await editorLink({
        baseUrl: 'material2d://app/',
        params: { gain: 1.28 },
        light: { height: 27 },
      });
      await page.evaluate((hash) => {
        location.hash = hash;
      }, new URL(next.url).hash);
      await page.waitForFunction(() => document.querySelector('#height').value === '27');
      await page.getByText('已就绪', { exact: true }).waitFor();
      assert.equal(await page.locator('#gain').inputValue(), '1.28');
      assert.equal(await page.locator('#filename').textContent(), 'court.webp');
      await page.getByRole('button', { name: '法线贴图', exact: true }).click();
      await page.getByRole('button', { name: '光照预览', exact: true }).click();
      await page.locator('#orbit').click();
      await page.getByText('暂停环绕').waitFor();
      if (process.env.MATERIAL2D_SCREENSHOT)
        await page.screenshot({ path: process.env.MATERIAL2D_SCREENSHOT });
      assert.deepEqual(errors, []);
    } catch (e) {
      console.error({
        errors,
        url: page.url().slice(0, 55),
        text: await page
          .locator('body')
          .innerText()
          .catch(() => ''),
      });
      throw e;
    }
  },
);
