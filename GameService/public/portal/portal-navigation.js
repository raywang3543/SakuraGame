const directions = {
  ArrowUp: 'up',
  ArrowDown: 'down',
  ArrowLeft: 'left',
  ArrowRight: 'right',
};
const portraitDirections = { up: 'right', right: 'down', down: 'left', left: 'up' };
const portraitViewport = window.matchMedia('(orientation: portrait)');
const controlSelector = '[data-filter], #search, #music-toggle, .fullscreen-toggle, .game-card, #clear-filters';
const actionSelector = '.card-action > a, .card-action > button';
const selectedFilter = '[data-filter][aria-pressed="true"]';
const repeatDelay = 300;
const repeatInterval = 120;

export function focusControl(control) {
  if (!control) return;
  control.focus({ preventScroll: true });
  (control.closest('.game-card') || control).scrollIntoView({ block: 'nearest', inline: 'nearest' });
}

function directionScore(origin, target, direction) {
  const horizontal = direction === 'left' || direction === 'right';
  const forward = direction === 'down' || direction === 'right';
  const [start, end, crossStart, crossEnd] = horizontal
    ? ['left', 'right', 'top', 'bottom']
    : ['top', 'bottom', 'left', 'right'];
  const distance = forward ? target[start] - origin[end] : origin[start] - target[end];
  if (distance < -1) return Infinity;

  // Prefer overlapping rows or columns, then the closest target within that lane.
  const crossGap = Math.max(0, origin[crossStart] - target[crossEnd], target[crossStart] - origin[crossEnd]);
  const crossOffset = Math.abs(origin[crossStart] + origin[crossEnd] - target[crossStart] - target[crossEnd]) / 2;
  return Math.max(0, distance) + crossGap * 4 + crossOffset * 0.25;
}

function visibleControls(root = document, selector = controlSelector) {
  return [...root.querySelectorAll(selector)]
    .filter(control => !control.matches(':disabled') && control.getClientRects().length > 0);
}

function focusFirstControl() {
  const controls = visibleControls();
  focusControl(controls.find(control => control.matches('.game-card'))
    || controls.find(control => control.matches(selectedFilter)));
}

function closestControl(active, controls, direction) {
  const origin = active.getBoundingClientRect();
  let closest;
  let bestScore = Infinity;
  for (const control of controls) {
    if (control === active) continue;
    const score = directionScore(origin, control.getBoundingClientRect(), direction);
    if (score < bestScore) {
      closest = control;
      bestScore = score;
    }
  }
  return closest;
}

function moveFocus(direction) {
  const active = document.activeElement;
  if (active?.matches('#search:not([readonly])')) return;
  const dialog = document.querySelector('#delete-dialog[open]');
  if (dialog) {
    const buttons = [...dialog.querySelectorAll('button:enabled')];
    focusControl(closestControl(active, buttons, direction));
    return;
  }
  // The portrait viewport turns the whole interface clockwise, including its focus rectangles.
  const viewportDirection = portraitViewport.matches ? portraitDirections[direction] : direction;

  if (!active || active === document.body || active.id === 'games') {
    focusFirstControl();
    return;
  }

  const card = active.closest('.game-card');
  // Directional input stays in the action row, even at its edges.
  const destinations = card && active !== card ? visibleControls(card, actionSelector) : visibleControls();
  const destination = closestControl(active, destinations, viewportDirection);
  if (destination?.id === 'search') destination.readOnly = true;
  focusControl(destination);
}

function backFromFocus() {
  const dialog = document.querySelector('#delete-dialog[open]');
  if (dialog) {
    dialog.querySelector('#delete-cancel:enabled')?.click();
    return;
  }
  const active = document.activeElement;
  if (active?.matches('#search:not([readonly])')) {
    active.readOnly = true;
    return;
  }
  const card = active?.closest('.game-card');
  focusControl(card && active !== card ? card : document.querySelector(selectedFilter));
}

function confirmFocus() {
  const active = document.activeElement;
  if (active?.id === 'search') {
    active.readOnly = false;
  } else if (active?.matches('.game-card')) {
    focusControl(visibleControls(active, actionSelector)[0]);
  } else if (active?.matches(`${controlSelector}, ${actionSelector}, #delete-dialog[open] button:enabled`)) {
    active.click();
  } else if (active === document.body || active?.id === 'games') {
    focusFirstControl();
  }
}

function gamepadDirection(gamepad) {
  // The standard layout has four independent D-pad buttons.
  const buttonDirections = ['up', 'down', 'left', 'right'];
  const index = buttonDirections.findIndex((_, offset) => gamepad.buttons[12 + offset]?.pressed);
  if (index >= 0) return buttonDirections[index];

  const [x = 0, y = 0] = gamepad.axes;
  if (Math.max(Math.abs(x), Math.abs(y)) < 0.55) return null;
  if (Math.abs(x) > Math.abs(y)) return x < 0 ? 'left' : 'right';
  return y < 0 ? 'up' : 'down';
}

function startGamepadNavigation(finishEntry, shell) {
  if (typeof navigator.getGamepads !== 'function') return;

  let frame = null;
  let gamepadIndex;
  let previous;
  let repeatAt = 0;

  function stopPolling() {
    if (frame !== null) cancelAnimationFrame(frame);
    frame = null;
    gamepadIndex = undefined;
    previous = undefined;
  }

  function poll(time) {
    frame = null;
    if (shell.inert) return stopPolling();
    let gamepads;
    try {
      gamepads = navigator.getGamepads();
    } catch {
      stopPolling();
      return;
    }
    const supported = Array.from(gamepads).filter(gamepad => gamepad?.mapping === 'standard');
    const gamepad = supported.find(device => device.index === gamepadIndex) || supported[0];
    if (!gamepad) {
      stopPolling();
      return;
    }
    if (gamepad.index !== gamepadIndex) {
      gamepadIndex = gamepad.index;
      previous = undefined;
    }
    frame = requestAnimationFrame(poll);

    const direction = gamepadDirection(gamepad);
    const confirm = Boolean(gamepad.buttons[0]?.pressed);
    const back = Boolean(gamepad.buttons[1]?.pressed);
    // Wait for release on connect or resume so a held button cannot start a game.
    if (!previous && (direction || confirm || back)) return;
    const last = previous;
    previous = { direction, confirm, back };
    if (finishEntry && (direction || confirm || back)) {
      finishEntry();
      finishEntry = null;
    }
    if (back && !last?.back) {
      backFromFocus();
    } else if (confirm && !last?.confirm) {
      confirmFocus();
    } else if (direction && (direction !== last?.direction || time >= repeatAt)) {
      repeatAt = time + (direction === last?.direction ? repeatInterval : repeatDelay);
      moveFocus(direction);
    }
  }

  function resumePolling() {
    if (frame === null && !document.hidden && document.hasFocus()) frame = requestAnimationFrame(poll);
  }

  window.addEventListener('gamepadconnected', resumePolling);
  shell.addEventListener('focusin', resumePolling);
  window.addEventListener('gamepaddisconnected', event => {
    if (event.gamepad.index === gamepadIndex) stopPolling();
    resumePolling();
  });
  window.addEventListener('focus', resumePolling);
  window.addEventListener('blur', stopPolling);
  window.addEventListener('pageshow', resumePolling);
  window.addEventListener('pagehide', stopPolling);
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) stopPolling();
    else resumePolling();
  });
  resumePolling();
}

export function initPortalNavigation(finishEntry) {
  const shell = document.querySelector('.page-shell');
  const search = document.querySelector('#search');
  // Without JavaScript the launch links retain their native tab order.
  for (const card of shell.querySelectorAll('.game-card')) {
    card.tabIndex = 0;
    card.setAttribute('aria-keyshortcuts', 'Enter Space');
    for (const action of card.querySelectorAll(actionSelector)) action.tabIndex = -1;
  }
  // Tab and pointer input keep the native editing behavior.
  search.addEventListener('blur', () => { search.readOnly = false; });
  search.addEventListener('pointerdown', () => { search.readOnly = false; });

  document.addEventListener('keydown', event => {
    if (shell.inert || event.defaultPrevented || event.isComposing || event.keyCode === 229
        || event.altKey || event.ctrlKey || event.metaKey || event.shiftKey) return;

    if (event.key === 'Escape') {
      event.preventDefault();
      if (!event.repeat) backFromFocus();
      return;
    }
    if (event.target === search) {
      if (!search.readOnly) return;
      if (event.key === 'Enter') {
        event.preventDefault();
        confirmFocus();
        return;
      }
    } else if (event.target.closest('input, textarea, select, [contenteditable]:not([contenteditable="false"])')) return;
    if ((event.key === 'Enter' || event.key === ' ') && event.target.closest('.game-card, #delete-dialog')) {
      event.preventDefault();
      if (!event.repeat) confirmFocus();
      return;
    }
    const direction = directions[event.key];
    if (!direction) return;
    event.preventDefault();
    moveFocus(direction);
  });
  startGamepadNavigation(finishEntry, shell);
}
