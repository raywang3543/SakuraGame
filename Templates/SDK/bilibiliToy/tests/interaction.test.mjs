import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {mkdtempSync, readFileSync, rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {test} from 'node:test';
import {fileURLToPath} from 'node:url';
import {runInNewContext} from 'node:vm';

const bridge = readFileSync(new URL('../assets/toy-safe-area.js', import.meta.url), 'utf8');

test('only explicit interaction queries use the shared SDK, including delayed loading', async () => {
  const window = new EventTarget();
  let script;
  const document = {createElement: () => ({}), head: {appendChild(s) {script = s;}}};
  runInNewContext(bridge, {window, document, setTimeout, clearTimeout});
  const query = window.sakuraToyInteraction;
  const calls = [];
  const pending = query('getAuthorRelation', {});
  const early = query('navigate', {type: 'space', id: '123'});
  assert.equal((await early).error, 'unavailable');
  window.toy = {
    getAuthorRelation(...args) {calls.push(args); return {status: 'unsupported'};},
    submitScore() {calls.push('write');},
  };
  script.onload();
  assert.equal((await pending).data.status, 'unsupported');
  assert.equal((await query('submitScore', {})).error, 'unsupported');
  assert.equal((await query('navigate', {type: 'video', id: 'BV17x411w7KC'})).error, 'unsupported');
  assert.equal((await query('navigate', {type: 'shop', id: '123'})).error, 'invalid_param');
  assert.equal((await query('getVideoUserActions', {})).error, 'unsupported');
  assert.equal((await window.sakuraToyRank('getAuthorRelation', {})).error, 'unsupported');
  window.dispatchEvent(new Event('pagehide'));
  assert.equal((await query('getAuthorRelation')).error, 'unavailable');
  window.dispatchEvent(new Event('pageshow'));
  assert.deepEqual(calls, [[]]);
  delete window.toy;
  assert.equal((await query('getAuthorRelation')).error, 'unavailable');
});

function mockSDK(record) {
  let index = 0;
  const author = {isFollowing: true, isAuthor: false, isOldFan: true, hasFanMedal: true,
    fanMedalName: '玩家', fanMedalLevel: 8, isFanMedalActive: false, isCharging: false, followTime: 12345};
  const item = {status: 'ok', aid: 170001, bvid: 'BV17x411w7KC', liked: true, coinCount: 2, favorited: false};
  return {
    getAuthorRelation(...args) {
      record(JSON.stringify(args));
      switch (++index) {
        case 1: return {status: 'ok', data: author};
        case 2: return {status: 'ok', data: {isFollowing: false, isAuthor: false, isOldFan: false,
          hasFanMedal: false, isCharging: false}};
        case 6: return {status: 'ok', data: {...author, isFollowing: 1}};
        default: return {status: ['unauthorized', 'unsupported', 'denied'][index - 3], data: author};
      }
    },
    getVideoUserActions(params) {
      record(JSON.stringify(params));
      if (params.videos) return {status: 'partial', items: [
        {...item, ref: params.videos[0]},
        {...item, aid: 42, bvid: 'BV1xx411c7mD', ref: params.videos[1], status: 'author_mismatch'},
      ]};
      switch (params.aids[0]) {
        case 1: return {status: 'ok', items: params.aids.map(aid => ({...item, aid, liked: false, coinCount: 0}))};
        case 2: return {status: 'unauthorized', items: [item]};
        case 3: return {status: 'ok', items: [{...item, aid: 3, liked: 'true'}]};
        case 4: return {status: 'ok', items: [item]};
        case 5: return {status: 'ok'};
        case 6: throw Object.assign(Error('Busy'), {code: 307044, type: 'http_error'});
      }
    },
  };
}

async function runDart(t, name, sdk, environment = {}) {
  const dir = mkdtempSync(join(tmpdir(), 'toy-interaction-'));
  t.after(() => rmSync(dir, {recursive: true, force: true}));
  const file = join(dir, 'test.js');
  execFileSync('dart', ['compile', 'js', '--enable-asserts', '-DBILIBILI_TOY=true',
    fileURLToPath(new URL(name + '.dart', import.meta.url)), '-o', file]);
  const calls = [];
  const done = Promise.withResolvers();
  const context = {
    record(json) {calls.push(JSON.parse(json));},
    addEventListener() {}, setTimeout, clearTimeout, queueMicrotask, ...environment,
    console: {log: done.resolve},
  };
  context.self = context.window = context;
  runInNewContext('window.toy = (' + sdk + ')(record);\n' + bridge + '\n' + readFileSync(file, 'utf8'), context);
  const timer = setTimeout(() => done.reject(Error('Dart test timed out')), 5000);
  t.after(() => clearTimeout(timer));
  assert.equal(await done.promise, 'interaction OK');
  return calls;
}

test('compiled Dart handles batch statuses, IDs, malformed data and rate limits without retries', async t => {
  const calls = await runDart(t, 'interaction_test', mockSDK);
  assert.deepEqual(calls, [
    [], [], [], [], [], [],
    {videos: [{bvid: 'BV17x411w7KC'}, {aid: 42}]},
    {aids: Array.from({length: 50}, (_, i) => i + 1)},
    ...[2, 3, 4, 5, 6].map(aid => ({aids: [aid]})),
  ]);
});

function navigationSDK(record) {
  return {
    async navigate({type, id}) {
      record(JSON.stringify([type, id]));
      if (mode === 'reject' || mode === 'early') returnToToy();
      if (mode === 'reject') throw Object.assign(Error('blocked'), {type: 'unsupported'});
    },
    getAuthorRelation() {
      record('"follow"');
      if (mode === 'guest') return {status: 'unauthorized'};
      return {status: 'ok', data: {isFollowing: mode !== 'like', isAuthor: false,
        hasFanMedal: false, isOldFan: false, isCharging: false}};
    },
    getVideoUserActions({videos}) {
      record(JSON.stringify(videos[0].bvid));
      if (mode === 'busy') throw Object.assign(Error('wait'), {type: 'http_error', code: 307044});
      return {status: mode === 'partial' ? 'partial' : 'ok', items: [{
        aid: 170001, bvid: mode === 'wrong' ? 'BV1xx411c7mD' : videos[0].bvid,
        status: 'ok', liked: mode !== 'follow', coinCount: 0, favorited: false,
      }]};
    },
  };
}

test('compiled unlock controller checks once per round trip and grants once', async t => {
  const events = new EventTarget();
  const document = Object.assign(new EventTarget(), {currentScript: {}, visibilityState: 'visible'});
  function visibility(state) {
    document.visibilityState = state;
    document.dispatchEvent(new Event('visibilitychange'));
  }
  const calls = await runDart(t, 'interaction_unlock_web', navigationSDK, {
    document, mode: 'follow',
    addEventListener: events.addEventListener.bind(events),
    removeEventListener: events.removeEventListener.bind(events),
    showOnly() {
      events.dispatchEvent(new Event('pageshow'));
      visibility('visible');
    },
    returnToToy() {
      visibility('hidden');
      visibility('visible');
      visibility('visible');
    },
    restoreFromCache() {
      events.dispatchEvent(new Event('pagehide'));
      visibility('hidden');
      visibility('visible');
      events.dispatchEvent(new Event('pageshow'));
    },
  });
  const bv = 'BV17x411w7KC';
  const space = ['space', '123'];
  const video = ['video', bv];
  assert.deepEqual(calls, [
    space, 'follow', bv, video, 'follow', bv, video,
    'follow', 'follow', bv, 'follow', bv, 'follow', bv,
    video, 'follow', bv,
    space, 'follow', video, bv,
    video, 'follow', bv, video, 'follow',
  ]);
});
