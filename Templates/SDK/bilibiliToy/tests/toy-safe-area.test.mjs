import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {test} from 'node:test';
import {runInNewContext} from 'node:vm';

const bridge = readFileSync(new URL('../assets/toy-safe-area.js', import.meta.url), 'utf8');
const state = (left, top, right, bottom) => ({safeArea: {left, top, right, bottom}});
const flush = () => new Promise(resolve => setImmediate(resolve));

function start(toy) {
  const window = Object.assign(new EventTarget(), {toy});
  runInNewContext(bridge, {window});
  return window;
}

test('initial CSS pixels reach late subscribers and zeros clear previous padding', async () => {
  let update;
  const window = start({
    getContainerState: async () => state(54, 48, 18, 26),
    onContainerChange(callback) { update = callback; return () => {}; },
  });
  await flush();
  const values = [];
  const off = window.sakuraWatchToySafeArea((...edges) => values.push(edges));
  update(state(0, 0, 0, 0));
  update(state(10, -1, 2, NaN));
  off();
  update(state(4, 5, 6, 7));
  assert.deepEqual(values, [[54, 48, 18, 26], [0, 0, 0, 0]]);
});

test('an old async read cannot overwrite a change or a restored page', async () => {
  let update, resolveRead, stops = 0;
  const window = start({
    getContainerState: () => new Promise(resolve => { resolveRead = resolve; }),
    onContainerChange(callback) { update = callback; return () => { stops++; }; },
  });
  const values = [];
  window.sakuraWatchToySafeArea((...edges) => values.push(edges));
  update(state(1, 2, 3, 4));
  resolveRead(state(0, 0, 0, 0));
  await flush();
  window.dispatchEvent(new Event('pagehide'));
  window.dispatchEvent(new Event('pageshow'));
  resolveRead(state(0, 30, 0, 15));
  await flush();
  assert.equal(stops, 1);
  assert.deepEqual(values, [[1, 2, 3, 4], [0, 30, 0, 15]]);
});

test('unsupported desktop SDK lets Flutter use its own layout', async () => {
  const window = start({
    getContainerState: async () => { throw Error('unsupported'); },
    onContainerChange() { throw Error('unsupported'); },
  });
  const values = [];
  window.sakuraWatchToySafeArea((...edges) => values.push(edges));
  await flush();
  assert.deepEqual(values, []);
});
