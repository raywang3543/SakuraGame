const assert = require('node:assert/strict');
const { test } = require('node:test');

async function fixture(t) {
  const { recordExposure, initReleaseAnimation } = await import('../public/portal/portal-release-animation.js');
  const storage = new Map();
  const root = new Set(['release-pending']);
  const document = Object.assign(new EventTarget(), {
    documentElement: { classList: { contains: name => root.has(name), remove: (...names) => names.forEach(name => root.delete(name)) } },
    hidden: false,
  });
  let notify;
  class IntersectionObserver {
    constructor(callback) { notify = callback; }
    observe() {}
    disconnect() {}
  }
  const window = Object.assign(new EventTarget(), { IntersectionObserver, matchMedia: () => ({ matches: true }) });
  const globals = {
    document, window, IntersectionObserver, location: { hash: '' },
    localStorage: { getItem: key => storage.get(key), setItem: (key, value) => storage.set(key, value) },
  };
  Object.assign(globalThis, globals);
  t.after(() => { for (const name in globals) delete globalThis[name]; });
  const animations = [];
  const calls = [];
  function animate(frames, options) {
    animations.push(frames);
    const call = { target: this, frames, options, cancelled: false };
    calls.push(call);
    return { finished: Promise.resolve(), cancel() { call.cancelled = true; } };
  }
  const art = { animate };
  const copy = { animate };
  const first = {
    dataset: { releaseKey: 'new:2' },
    offsetWidth: 300, offsetHeight: 400,
    children: [art, copy],
    querySelector: selector => ({ '.card-art': art, '.card-copy': copy })[selector],
    animate,
  };
  const library = { clientHeight: 600, scrollTop: 0, classList: { add() {}, remove() {} } };
  return {
    recordExposure, storage, animations, calls, document, first, art, copy,
    init: (others = [], refresh) => initReleaseAnimation(library, [first, ...others], refresh, false),
    intersect: isIntersecting => notify([{ isIntersecting }]),
  };
}

function checkGrowth(card, start) {
  const width = frame => Number(frame.transform.match(/scale\(([\d.]+)/)?.[1] ?? 1);
  const elapsed = frame => Math.round(frame.offset * card.options.duration);
  const frames = card.frames.filter(frame => elapsed(frame) >= start && elapsed(frame) <= 580);
  assert.equal(elapsed(frames.at(-1)), 580);
  assert.equal(width(frames[0]), 0.01);
  assert.equal(frames[0].opacity, 0);
  assert.ok(frames.every((frame, i) => !i || width(frame) > width(frames[i - 1])));
  const small = frames.find(frame => width(frame) >= 0.15);
  const medium = frames.find(frame => width(frame) >= 0.5);
  const large = frames.find(frame => width(frame) >= 0.9);
  assert.equal(small.opacity, 1);
  assert.ok(elapsed(medium) - elapsed(small) >= 100);
  assert.ok(elapsed(large) - elapsed(medium) >= 100);
  assert.ok(width(frames.at(-1)) > 1);
}

test('the grid makes room before the complete new card grows from the centre', async t => {
  const { init, first, intersect, animations, calls } = await fixture(t);
  window.matchMedia = () => ({ matches: false });
  const old = { ...first, dataset: { releaseKey: 'old:1' }, offsetWidth: 300, offsetHeight: 200 };
  const counts = [];
  const finish = init([old], cards => {
    counts.push(cards.length);
    old.offsetLeft = cards.length === 1 ? 4 : 320;
    old.offsetTop = 4;
  });
  assert.deepEqual(counts, [1, 2]);
  assert.equal(animations.length, 0);
  intersect(true);
  assert.match(animations[0][0].transform, /^translate\(-316px, 0px\)/);
  const shift = calls.find(call => call.target === old).options;
  const card = calls.find(call => call.target === first);
  assert.equal(shift.delay + shift.duration / 2, 157.5);
  assert.equal(card.frames[1].offset * card.options.duration, 157.5);
  assert.equal(card.frames[1].opacity, 0);
  checkGrowth(card, shift.delay + shift.duration / 2);
  assert.ok(animations.flat().every(frame => !frame.clipPath));
  finish();
});

test('a single card grows immediately, rocks both ways and keeps its content visible until interrupted', async t => {
  const { init, first, art, copy, intersect, calls } = await fixture(t);
  window.matchMedia = () => ({ matches: false });
  init();
  intersect(true);
  const card = calls.find(call => call.target === first);
  assert.equal(card.options.duration, 940);
  checkGrowth(card, 0);
  assert.ok(card.frames.some(frame => frame.transform.includes('rotate(-3deg) scale(1.08')));
  assert.ok(card.frames.some(frame => frame.transform.includes('rotate(1.5deg) scale(0.97')));
  assert.equal(card.frames.at(-1).transform, 'none');
  assert.ok(calls.find(call => call.target === art).options.delay > 0);
  assert.ok(calls.filter(call => call.target === art || call.target === copy)
    .every(call => call.frames.every(frame => frame.opacity === undefined)));
  window.dispatchEvent(new Event('pointerdown'));
  assert.ok(calls.every(call => call.cancelled));
});

test('a wide banner pushes the row down with successive recoil and limits tilt', async t => {
  const { init, first, intersect, calls } = await fixture(t);
  window.matchMedia = () => ({ matches: false });
  first.offsetWidth = 1200;
  first.offsetHeight = 220;
  const others = [0, 1, 2].map(i => ({
    ...first, offsetWidth: 390, offsetLeft: i * 400, dataset: { releaseKey: 'old:' + i },
  }));
  init(others, cards => {
    for (const card of others) card.offsetTop = cards.length === 3 ? 4 : 240;
  });
  intersect(true);
  assert.ok(calls.some(call => call.frames[0].transform?.startsWith('translate(0px, -236px)')));
  const hits = calls.filter(call => call.frames[0].scale)
    .map(call => call.frames.find(frame => frame.translate === '0 9px').offset);
  assert.ok(hits[0] < hits[1] && hits[1] < hits[2]);
  assert.ok(calls.some(call => call.target === first && call.frames.some(frame => frame.transform?.includes('rotate(-1deg)'))));
});

test('only the latest release enters, including after a republish', async t => {
  const { recordExposure } = await fixture(t);
  assert.equal(recordExposure([]), false);
  assert.equal(recordExposure(['new:2', 'old:1']), true);
  assert.equal(recordExposure(['new:2', 'old:1']), false);
  assert.equal(recordExposure(['old:1']), false);
  assert.equal(recordExposure(['old:3', 'new:2']), true);
  assert.equal(recordExposure(['new:2']), false);
});

test('unavailable storage leaves the grid static', async t => {
  const { recordExposure } = await fixture(t);
  localStorage.setItem = () => { throw new Error('quota exceeded'); };
  assert.equal(recordExposure(['new:2']), false);
  localStorage.getItem = () => { throw new Error('disabled'); };
  assert.equal(recordExposure(['new:2']), false);
});

test('waits for both foreground and intersection, and reduces motion to a fade', async t => {
  const { init, document, intersect, storage, animations } = await fixture(t);
  document.hidden = true;
  init();
  intersect(false);
  intersect(true);
  assert.equal(storage.size, 0);
  document.hidden = false;
  document.dispatchEvent(new Event('visibilitychange'));
  assert.deepEqual(animations, [[{ opacity: 0 }, { opacity: 1 }]]);
  assert.deepEqual(JSON.parse(storage.get('portal.seenReleases')), ['new:2']);
});

test('a pending entry skips a release already seen in another tab', async t => {
  const { init, intersect, recordExposure, animations } = await fixture(t);
  init();
  recordExposure(['new:2']);
  intersect(true);
  assert.equal(animations.length, 0);
});

test('navigation cancels a pending entry even if an observer callback is queued', async t => {
  const { init, intersect, animations } = await fixture(t);
  init();
  window.dispatchEvent(new Event('keydown'));
  intersect(true);
  assert.equal(animations.length, 0);
});
