const assert = require('node:assert/strict');
const { test } = require('node:test');

async function navigation(t) {
  const gamepad = { index: 0, mapping: 'standard', buttons: [], axes: [] };
  const search = new EventTarget();
  const shell = new EventTarget();
  let poll;
  globalThis.window = Object.assign(new EventTarget(), { matchMedia: () => ({ matches: false }) });
  globalThis.document = Object.assign(new EventTarget(), {
    body: {}, hasFocus: () => true,
    querySelector: selector => ({ '.page-shell': shell, '#search': search })[selector],
  });
  globalThis.requestAnimationFrame = callback => { poll = callback; return 1; };
  navigator.getGamepads = () => [gamepad];
  t.after(() => {
    delete navigator.getGamepads;
    delete globalThis.requestAnimationFrame;
    delete globalThis.document;
    delete globalThis.window;
  });

  const clicks = [];
  function control(selector, left, width, parent) {
    return {
      matches(query) {
        return query === ':disabled' ? this.disabled : query.split(', ').includes(selector);
      },
      closest(query) { return this.matches(query) ? this : parent?.closest(query); },
      getBoundingClientRect: () => ({ left, right: left + width, top: 0, bottom: 20 }),
      getClientRects() { return this.hidden ? [] : [this.getBoundingClientRect()]; },
      setAttribute() {},
      scrollIntoView() {},
      focus() { document.activeElement = this; },
      click() { clicks.push(this); },
    };
  }
  const cards = [0, 120, 240].map(left => {
    const card = control('.game-card', left, 110);
    card.actions = ['a', 'button', 'button'].map((tag, i) =>
      control(`.card-action > ${tag}`, left + i * 40, 30, card));
    card.querySelectorAll = query => card.actions.filter(action => action.matches(query));
    return card;
  });
  shell.querySelectorAll = document.querySelectorAll = query => cards.filter(card => card.matches(query));
  const { initPortalNavigation } = await import('../public/portal/portal-navigation.js');
  initPortalNavigation();
  cards[0].focus();
  poll(0);

  function key(key, repeat = false) {
    const event = Object.assign(new Event('keydown', { cancelable: true }), { key, repeat });
    Object.defineProperty(event, 'target', { value: document.activeElement });
    document.dispatchEvent(event);
    assert.ok(event.defaultPrevented);
    return document.activeElement;
  }
  function press(index) {
    gamepad.buttons[index] = { pressed: true };
    poll(16);
    poll(32);
    gamepad.buttons[index].pressed = false;
    poll(48);
    return document.activeElement;
  }
  return { cards, clicks, key, press };
}

test('keyboard confirms a card before activating actions and Escape restores its border', async t => {
  const { cards, key, clicks } = await navigation(t);
  const [launch, remake, remove] = cards[1].actions;
  assert.equal(key('ArrowRight'), cards[1]);
  assert.equal(key('Enter'), launch);
  assert.equal(key('Enter', true), launch);
  assert.equal(key('ArrowLeft'), launch);
  assert.equal(key('ArrowRight'), remake);
  assert.equal(key('ArrowRight'), remove);
  assert.equal(key('ArrowRight'), remove);
  assert.deepEqual(clicks, []);
  assert.equal(key('Escape'), cards[1]);
  assert.equal(key('ArrowRight'), cards[2]);
  assert.equal(key(' '), cards[2].actions[0]);
  key('Enter');
  assert.deepEqual(clicks, [cards[2].actions[0]]);
});

test('gamepad stays inside the confirmed card and skips disabled or hidden actions', async t => {
  const { cards, press, clicks } = await navigation(t);
  const [launch, remake, remove] = cards[1].actions;
  remake.disabled = true;
  assert.equal(press(15), cards[1]);
  assert.equal(press(0), launch);
  assert.equal(press(15), remove);
  assert.equal(press(14), launch);
  remove.hidden = true;
  assert.equal(press(15), launch);
  assert.deepEqual(clicks, []);
  assert.equal(press(1), cards[1]);
  assert.equal(press(14), cards[0]);
});
