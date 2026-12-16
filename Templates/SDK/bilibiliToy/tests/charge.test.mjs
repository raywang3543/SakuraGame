import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {mkdtempSync, readFileSync, rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {test} from 'node:test';
import {fileURLToPath} from 'node:url';
import {runInNewContext} from 'node:vm';

const bridge = readFileSync(new URL('../assets/toy-safe-area.js', import.meta.url), 'utf8');

test('no implicit charge calls, cross-bridge dispatch or deferred cashier launches', async () => {
  const window = new EventTarget();
  let script;
  const document = {
    createElement: () => ({}),
    head: {appendChild: element => {script = element;}},
  };
  runInNewContext(bridge, {window, document, setTimeout, clearTimeout});
  const params = {minPrice: 600};
  const early = window.sakuraToyCharge('openChargePanel', params);
  const calls = [];
  window.toy = {
    getChargeUnlock() {calls.push('query');},
    openChargePanel() {calls.push('panel');},
    submitScore() {calls.push('score');},
  };
  script.onload();
  assert.equal((await early).error, 'unavailable');
  assert.equal((await window.sakuraToyRank('openChargePanel', params)).error, 'unsupported');
  assert.equal((await window.sakuraToyCharge('submitScore', {})).error, 'unsupported');
  assert.equal(window.sakuraWatchToyCharge(() => {}), null);
  assert.deepEqual(calls, []);
  const opened = window.sakuraToyCharge('openChargePanel', params);
  assert.deepEqual(calls, ['panel']); // Before yielding the click event.
  await opened;
  window.dispatchEvent(new Event('pagehide'));
  assert.equal((await window.sakuraToyCharge('openChargePanel', params)).error, 'unavailable');
  assert.deepEqual(calls, ['panel']);
});

function createToy(record) {
  let listener;
  return {
    async getChargeUnlock({minPrice}) {
      record('query', minPrice);
      if (minPrice === 1200) return {status: 'unauthorized', data: {unlocked: true}};
      if (minPrice === 1000000) return {status: 'ok', data: {unlocked: 'true'}};
      return {status: 'ok', data: {unlocked: minPrice === 1}};
    },
    onChargeUnlockChange(callback) {
      record('watch');
      listener = callback;
      return () => {listener = null; record('off');};
    },
    async openChargePanel({minPrice}) {
      record('panel', minPrice);
      if (minPrice === 1800) throw Object.assign(Error('Busy'), {type: 'http_error', code: 307044});
      setTimeout(() => {
        listener({status: 'ok', data: {unlocked: true}});
        listener({status: 'denied'});
      }, 0);
    },
  };
}

test('compiled Dart keeps prices in fen and separates panel launch from unlock', async t => {
  const dir = mkdtempSync(join(tmpdir(), 'toy-charge-'));
  t.after(() => rmSync(dir, {recursive: true, force: true}));
  const file = join(dir, 'test.js');
  execFileSync('dart', ['compile', 'js', '--enable-asserts', '-DBILIBILI_TOY=true',
    fileURLToPath(new URL('charge_test.dart', import.meta.url)), '-o', file]);
  const calls = [];
  const done = Promise.withResolvers();
  const context = {
    record(...args) {calls.push(args);},
    addEventListener() {}, setTimeout, clearTimeout, queueMicrotask,
    console: {log: done.resolve},
  };
  context.self = context.window = context;
  const fixture = `window.toy = (${createToy})(record);\n`;
  runInNewContext(fixture + bridge + '\n' + readFileSync(file, 'utf8'), context);
  const timer = setTimeout(() => done.reject(Error('Dart test timed out')), 5000);
  t.after(() => clearTimeout(timer));
  assert.equal(await done.promise, 'charge OK');
  assert.deepEqual(calls, [
    ['query', 600], ['watch'], ['panel', 600], ['off'],
    ['query', 1], ['query', 1200], ['query', 1000000], ['panel', 1800],
  ]);
});
