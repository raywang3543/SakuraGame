import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {mkdtempSync, readFileSync, rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {test} from 'node:test';
import {fileURLToPath} from 'node:url';
import {runInNewContext} from 'node:vm';

const bridge = readFileSync(new URL('../assets/toy-safe-area.js', import.meta.url), 'utf8');

test('startup only probes input support, even after restore or delayed SDK load', async () => {
  const window = new EventTarget();
  let script;
  const document = {
    createElement: () => ({}),
    head: {appendChild: element => {script = element;}},
  };
  runInNewContext(bridge, {window, document, setTimeout, clearTimeout});
  const probes = [];
  const calls = [];
  const query = () => window.sakuraToyText('isSupport', {ability: 'checkInputSafety'});
  const pending = query();
  window.toy = {
    isSupport(name) {probes.push(name); return name === 'checkInputSafety';},
    checkInputSafety({text}) {calls.push(text); return {passed: true, status: 'ok'};},
    llmChat() {calls.push('chat');},
    submitScore() {calls.push('score');},
  };
  script.onload();
  assert.equal((await pending).data, true);
  assert.deepEqual(probes, ['checkInputSafety']);
  assert.equal((await window.sakuraToyText('llmChat', {})).error, 'unsupported');
  assert.equal((await window.sakuraToyText('submitScore', {})).error, 'unsupported');
  assert.equal((await window.sakuraToyRank('checkInputSafety', {})).error, 'unsupported');
  window.dispatchEvent(new Event('pagehide'));
  assert.equal((await window.sakuraToyText('checkInputSafety', {})).error, 'unavailable');
  window.dispatchEvent(new Event('pageshow'));
  assert.equal((await query()).data, true);
  assert.deepEqual(probes, ['checkInputSafety', 'llmChat', 'checkInputSafety']);
  assert.deepEqual(calls, []);
  await window.sakuraToyText('checkInputSafety', {text: 'ok'});
  assert.deepEqual(calls, ['ok']);
});

test('old host or failed probe cannot authorize a submission', async () => {
  for (const isSupport of [undefined, () => false, async () => {throw Error('offline');}]) {
    const window = new EventTarget();
    let calls = 0;
    window.toy = {isSupport, checkInputSafety() {calls++;}, llmChat() {calls++;}};
    runInNewContext(bridge, {window});
    for (const name of ['checkInputSafety', 'llmChat']) {
      assert.equal((await window.sakuraToyText(name, {})).error, 'unsupported');
    }
    assert.equal(calls, 0);
  }
});

function mockSDK(record) {
  let count = 0;
  return {
    isSupport: async () => true,
    checkInputSafety(params) {
      record(JSON.stringify(params));
      switch (params.text) {
        case '好': return {status: 'ok', passed: true};
        case 'reject': return {status: 'rejected', passed: false};
        case 'offline': return {status: 'unavailable', passed: false};
        case 'contradictory': return {status: 'rejected', passed: true};
        case 'busy': throw Object.assign(Error('Busy'), {type: 'http_error', code: 307044});
        case 'guest': throw Object.assign(Error('Guest'), {type: 'not_logged_in'});
        default: return {passed: true};
      }
    },
    llmChat(params) {
      record(JSON.stringify(params));
      if (++count === 2) throw Object.defineProperty(Error('Quota'), 'llmCode', {value: 'up_quota_exceeded'});
      if (count > 2) return {};
      return {content: '旋转', finishReason: 'stop', usage: {inputTokens: 10, outputTokens: 2}};
    },
  };
}

test('compiled Dart checks responses, serializes chat, preserves SDK errors and never retries', async t => {
  const dir = mkdtempSync(join(tmpdir(), 'toy-text-'));
  t.after(() => rmSync(dir, {recursive: true, force: true}));
  const file = join(dir, 'test.js');
  execFileSync('dart', ['compile', 'js', '--enable-asserts', '-DBILIBILI_TOY=true',
    fileURLToPath(new URL('text_test.dart', import.meta.url)), '-o', file]);
  const calls = [];
  const done = Promise.withResolvers();
  const context = {
    record(json) {calls.push(JSON.parse(json));},
    addEventListener() {}, setTimeout, clearTimeout, queueMicrotask,
    console: {log: done.resolve},
  };
  context.self = context.window = context;
  runInNewContext('window.toy = (' + mockSDK + ')(record);\n' + bridge + '\n' + readFileSync(file, 'utf8'), context);
  const timer = setTimeout(() => done.reject(Error('Dart test timed out')), 5000);
  t.after(() => clearTimeout(timer));
  assert.equal(await done.promise, 'text OK');
  assert.deepEqual(calls[0], {text: '好', scene: 'game:chat.1'});
  assert.equal(calls.length, 10);
  const user = {role: 'user', content: '下一步？'};
  assert.deepEqual(calls[7], {
    messages: [{role: 'system', content: '简答'}, {role: 'assistant', content: '你好'}, user],
    maxTokens: 128, temperature: 0,
  });
  assert.deepEqual(calls[8], {messages: [user]});
});
