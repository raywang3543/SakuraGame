const assert = require('node:assert/strict');
const { test } = require('node:test');
const { setImmediate } = require('node:timers/promises');

async function player(t, decode = async url => url) {
  const { initPortalAudio } = await import('../public/portal/portal-audio.js');
  const requests = [];
  const sources = [];
  const button = Object.assign(new EventTarget(), {
    setAttribute(key, value) { this[key] = value; },
    getAttribute(key) { return this[key]; },
    contains(target) { return this === target; },
  });
  const context = {
    state: 'running', currentTime: 0,
    async resume() { this.state = 'running'; },
    async suspend() { this.state = 'suspended'; },
    decodeAudioData: decode,
    createBufferSource() {
      return {
        connect(node) { return node; },
        start() { sources.push(this); },
        stop(time = 0) { this.stopTime = time; },
      };
    },
    createGain() {
      const gain = {
        cancelScheduledValues() {},
        setValueAtTime(value) { this.value = value; },
        linearRampToValueAtTime(value) { this.value = value; },
      };
      return { gain, connect() {} };
    },
  };
  const library = Object.assign(new EventTarget(), { querySelector: () => true });
  const storage = new Map();
  const globals = {
    window: new EventTarget(),
    document: Object.assign(new EventTarget(), { querySelector: () => button }),
    AudioContext: class { constructor() { return context; } },
    localStorage: { getItem: key => storage.get(key), setItem: (key, value) => storage.set(key, value) },
  };
  globals.window.AudioContext = globals.AudioContext;
  Object.assign(globalThis, globals);
  t.after(() => { for (const name in globals) delete globalThis[name]; });
  t.mock.method(globalThis, 'fetch', async (url, { signal }) => {
    requests.push({ url, signal });
    return { ok: true, arrayBuffer: async () => url };
  });
  t.mock.timers.enable({ apis: ['setTimeout'] });
  const music = initPortalAudio(library);
  const focus = card => {
    library.closest = () => card;
    library.dispatchEvent(new Event('focusin'));
  };
  const tick = async (ms = 250) => {
    t.mock.timers.tick(ms);
    await setImmediate();
  };
  return { button, storage, context, requests, sources, focus, tick, music };
}

const first = { dataset: { bgm: '/first.mp3' } };
const second = { dataset: { bgm: '/second.mp3' } };
const silent = { dataset: {} };

test('focus changes debounce by card, preserve a loop and fade to silence', async t => {
  const { requests, sources, focus, tick } = await player(t);
  focus(second);
  await tick(200);
  focus(first);
  await tick(249);
  assert.equal(requests.length, 0);
  await tick(1);
  assert.equal(sources[0].loop, true);
  focus(first);
  focus(null);
  await tick();
  assert.equal(requests.length, 1);
  assert.equal(sources[0].stopTime, undefined);
  focus(silent);
  await tick();
  assert.equal(sources[0].stopTime, 0.6);
  assert.equal(requests.length, 1);
});

test('a late decode cannot supersede the most recent selection', async t => {
  const late = Promise.withResolvers();
  const { requests, sources, focus, tick, music } = await player(t, url => url === first.dataset.bgm ? late.promise : url);
  focus(first);
  await tick();
  focus(second);
  assert.equal(requests[0].signal.aborted, true);
  await tick();
  late.resolve(first.dataset.bgm);
  await tick();
  assert.deepEqual(sources.map(source => source.buffer), [second.dataset.bgm]);
  music.removed(second);
  await tick();
  assert.equal(sources[0].stopTime, 0.6);
});

test('blocked autoplay retries on interaction and a broken track fades the old music out', async t => {
  const { button, context, requests, sources, focus, tick } = await player(t, async url => {
    if (url === second.dataset.bgm) throw new Error('Invalid audio');
    return url;
  });
  context.state = 'suspended';
  focus(first);
  await tick();
  assert.equal(button.getAttribute('aria-pressed'), 'false');
  assert.equal(requests.length, 0);
  document.dispatchEvent(new Event('keydown'));
  await tick();
  assert.equal(sources[0].buffer, first.dataset.bgm);
  focus(second);
  await tick();
  assert.equal(sources[0].stopTime, 0.6);
  assert.equal(sources.length, 1);
});

test('backgrounding pauses without restarting and mute follows focus until enabled', async t => {
  const { button, context, requests, sources, storage, focus, tick } = await player(t);
  focus(first);
  await tick();
  document.hidden = true;
  document.dispatchEvent(new Event('visibilitychange'));
  assert.equal(context.state, 'suspended');
  document.hidden = false;
  document.dispatchEvent(new Event('visibilitychange'));
  await tick();
  assert.equal(context.state, 'running');
  assert.equal(requests.length, 1);
  button.dispatchEvent(new Event('click'));
  assert.equal(storage.get('portal.musicMuted'), 'true');
  focus(second);
  await tick();
  assert.equal(sources[0].stopTime, 0);
  assert.equal(requests.length, 1);
  button.dispatchEvent(new Event('click'));
  await tick();
  assert.equal(sources[1].buffer, second.dataset.bgm);
  window.dispatchEvent(new Event('pagehide'));
  assert.equal(context.state, 'suspended');
  window.dispatchEvent(new Event('pageshow'));
  await tick();
  assert.equal(context.state, 'running');
  assert.equal(requests.length, 2);
});

test('an embedded game keeps the library quiet across gestures and tab changes', async t => {
  const { music, context, focus, tick, sources, button } = await player(t);
  focus(first);
  await tick();
  music.setPlayingGame(true);
  document.dispatchEvent(new Event('click'));
  document.dispatchEvent(new Event('keydown'));
  document.dispatchEvent(new Event('visibilitychange'));
  assert.equal(context.state, 'suspended');
  music.setPlayingGame(false);
  await tick();
  assert.equal(context.state, 'running');
  assert.equal(sources.length, 1);
  button.dispatchEvent(new Event('click'));
  music.setPlayingGame(true);
  music.setPlayingGame(false);
  assert.equal(context.state, 'suspended');
});
