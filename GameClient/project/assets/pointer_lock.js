(function (homeUrl, gamePath) {
  const origin = new URL(homeUrl).origin;
  const inGame = () => location.origin === origin && location.pathname.startsWith(gamePath);
  const bridge = window.webkit?.messageHandlers?.sakuraPointerLock;
  if (!bridge || !inGame() || window.__sakuraPointerLock) return;

  let target = null;
  let capture = null;
  let pending = null;
  let pointerId = 1;
  let clientX = 0;
  let clientY = 0;

  function notify(name) {
    // Keep the game's Escape handler ahead of the unlock notification.
    setTimeout(() => document.dispatchEvent(new Event(name)), 0);
  }

  function release(id) {
    if (id !== capture || !target) return;
    target = null;
    capture = null;
    notify('pointerlockchange');
  }

  function exit() {
    pending = null;
    if (!target) return;
    const id = capture;
    release(id);
    bridge.postMessage(id).catch(() => {});
  }

  const available = element => inGame() && !document.hidden && document.hasFocus() &&
    element.isConnected && element.ownerDocument === document;

  async function request() {
    if (!available(this) || pending) {
      notify('pointerlockerror');
      throw new DOMException('Pointer lock unavailable', 'InvalidStateError');
    }
    if (capture !== null) {
      target = this;
      notify('pointerlockchange');
      return;
    }

    // The native window also checks for a recent physical click or key press.
    const requestToken = {};
    pending = requestToken;
    try {
      const id = await bridge.postMessage('lock');
      if (!id) throw new DOMException('Pointer lock denied', 'NotAllowedError');
      if (pending !== requestToken || !available(this)) {
        await bridge.postMessage(id);
        throw new DOMException('Pointer lock cancelled', 'AbortError');
      }
      capture = id;
      target = this;
      notify('pointerlockchange');
    } catch (error) {
      notify('pointerlockerror');
      throw error;
    } finally {
      if (pending === requestToken) pending = null;
    }
  }

  function move(id, dx, dy, buttons) {
    if (capture !== id || !target) return false;
    if (!available(target)) {
      exit();
      return false;
    }

    // Split large frame totals locally so games filtering single-event spikes
    // still receive the entire turn, with only one WebKit call per frame.
    const count = Math.ceil(Math.max(Math.abs(dx), Math.abs(dy)) / 400);
    for (let n = count; n > 0 && capture === id; --n) {
      const movementX = Math.round(dx / n);
      const movementY = Math.round(dy / n);
      dx -= movementX;
      dy -= movementY;
      const init = {
        bubbles: true, cancelable: true, composed: true, view: window,
        clientX, clientY, movementX, movementY, buttons,
      };
      target.dispatchEvent(new PointerEvent('pointermove', {
        ...init, pointerType: 'mouse', pointerId, isPrimary: true, button: -1,
      }));
      if (capture === id) target.dispatchEvent(new MouseEvent('mousemove', init));
    }
    return true;
  }

  Object.defineProperty(window, '__sakuraPointerLock', { value: Object.freeze({ move, release }) });
  Object.defineProperty(document, 'pointerLockElement', { configurable: true, get: () => target });
  Element.prototype.requestPointerLock = request;
  document.exitPointerLock = exit;

  window.addEventListener('pointerdown', event => {
    if (!event.isTrusted || event.pointerType !== 'mouse' || target) return;
    pointerId = event.pointerId;
    clientX = event.clientX;
    clientY = event.clientY;
  }, true);
  window.addEventListener('keydown', event => {
    if (event.isTrusted && event.key === 'Escape') exit();
  }, true);
  window.addEventListener('blur', exit);
  window.addEventListener('pagehide', exit);
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) exit();
  });
})
