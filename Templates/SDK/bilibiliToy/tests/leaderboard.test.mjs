import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {mkdtempSync, readFileSync, rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {test} from 'node:test';
import {fileURLToPath} from 'node:url';
import {runInNewContext} from 'node:vm';

const bridge = readFileSync(new URL('../assets/toy-safe-area.js', import.meta.url), 'utf8');

function start() {
  const window = new EventTarget();
  const scripts = [];
  const document = {
    createElement: tag => ({tag}),
    head: {appendChild: script => scripts.push(script)},
  };
  runInNewContext(bridge, {window, document, setTimeout, clearTimeout});
  assert.equal(scripts.length, 1);
  return {window, script: scripts[0]};
}

test('rank calls wait for the shared SDK, independent of safe-area support', async () => {
  const {window, script} = start();
  const pending = window.sakuraToyRank('submitScore', {score: 5});
  window.toy = {
    best: 7,
    async submitScore({score}) {return {score: Math.max(score, this.best)};},
  };
  script.onload();
  assert.equal((await pending).data.score, 7);
  assert.equal((await window.sakuraToyRank('getRankInfo', {})).error, 'unsupported');
  window.dispatchEvent(new Event('pagehide'));
  assert.equal((await window.sakuraToyRank('submitScore', {})).error, 'unavailable');
});

test('failed load releases pending calls without replaying writes', async () => {
  const {window, script} = start();
  const pending = window.sakuraToyRank('submitScore', {score: 0});
  script.onerror();
  assert.equal((await pending).error, 'unavailable');
});

function createToy(record) {
  const row = {rank: 1, score: -7, nickname: '花', avatar: '//a'};
  const toy = {
    async submitScore() {return {score: 16777215};},
    async getRankList({board}) {return board === 4 ? [{}] : board === 1 ? [row] : [];},
    async getRankInfo({board}) {
      if (board === 2) throw {type: 'unsupported'};
      if (board === 3) throw Object.assign(Error('Slow down'), {type: 'http_error', code: 307044});
      return {total: 315, list: [row]};
    },
    async getMyRank({period}) {
      const ranked = period === 'month';
      return {ranked, rank: ranked ? 3 : 0, score: 0};
    },
    async clearScore() {},
  };
  for (const [method, fn] of Object.entries(toy)) {
    toy[method] = params => {
      record(method, params);
      return fn(params);
    };
  }
  return toy;
}

test('compiled Dart calls the SDK and parses real response shapes', async t => {
  const dir = mkdtempSync(join(tmpdir(), 'toy-rank-'));
  t.after(() => rmSync(dir, {recursive: true, force: true}));
  const file = join(dir, 'test.js');
  execFileSync('dart', ['compile', 'js', '--enable-asserts', '-DBILIBILI_TOY=true',
    fileURLToPath(new URL('leaderboard_test.dart', import.meta.url)), '-o', file]);

  const calls = [];
  const done = Promise.withResolvers();
  const context = {
    record(method, params) {calls.push([method, structuredClone(params)]);},
    addEventListener() {}, setTimeout, clearTimeout, queueMicrotask,
    console: {log: done.resolve},
  };
  context.self = context.window = context;
  // Build SDK response objects in the same JS realm as Dart's dartify().
  const fixture = `window.toy = (${createToy})(record);\n`;
  runInNewContext(fixture + bridge + '\n' + readFileSync(file, 'utf8'), context);
  const timer = setTimeout(() => done.reject(Error('Dart test timed out')), 5000);
  t.after(() => clearTimeout(timer));
  assert.equal(await done.promise, 'leaderboard OK');
  assert.deepEqual(calls, [
    ['submitScore', {board: 5, score: -16777216}],
    ['getRankList', {board: 1, period: 'all'}],
    ['getRankInfo', {board: 1, period: 'week', limit: 1}],
    ['getRankInfo', {board: 2, period: 'day'}],
    ['getRankList', {board: 2, period: 'day'}],
    ['getMyRank', {board: 1, period: 'month'}],
    ['getMyRank', {board: 1, period: 'all'}],
    ['clearScore', {boards: [5, 1]}],
    ['getRankInfo', {board: 3, period: 'all'}],
    ['getRankList', {board: 4, period: 'all'}],
  ]);
});
