// GameClient intercepts top-level launch links to open its native game window.
function inWebView() {
  const agent = navigator.userAgent;
  return window.chrome?.webview || /; wv\)/.test(agent)
    || (/AppleWebKit/.test(agent) && !/Safari\//.test(agent));
}

export function fullscreenKey(event) {
  if (event.key.toLowerCase() !== 'f' || event.defaultPrevented
      || event.isComposing || event.keyCode === 229
      || event.altKey || event.ctrlKey || event.metaKey || event.shiftKey) return false;
  // A game may render its text fields inside a shadow root.
  const target = event.composedPath()[0];
  return !target.isContentEditable
    && !target.closest?.('input:not([readonly]), textarea, select, [role="textbox"]');
}

export function initPortalPlayer(library, music, announce) {
  if (!document.fullscreenEnabled || inWebView() || window !== window.top) return;

  const shell = library.closest('.page-shell');
  const toggle = document.createElement('button');
  toggle.type = 'button';
  toggle.className = 'fullscreen-toggle';
  toggle.setAttribute('aria-keyshortcuts', 'F');
  toggle.innerHTML = `
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"
        stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
      <path class="expand" d="M4 9V4h5m6 0h5v5m0 6v5h-5m-6 0H4v-5"/>
      <path class="shrink" d="M9 4v5H4m16 0h-5V4m0 16v-5h5M4 15h5v5"/>
    </svg>`;
  document.querySelector('#music-toggle').after(toggle);

  // Keep the game outside the library's rotated portrait layout.
  const player = document.createElement('div');
  player.id = 'game-player';
  player.hidden = true;
  player.innerHTML = `
    <details class="player-menu">
      <summary aria-label="游戏菜单" title="游戏菜单">
        <svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
          <circle cx="12" cy="5" r="2"/><circle cx="12" cy="12" r="2"/><circle cx="12" cy="19" r="2"/>
        </svg>
      </summary>
      <div class="player-actions">
        <button type="button" class="return-library">返回游戏库</button>
      </div>
    </details>
    <div class="player-status" role="status"></div>`;
  document.body.append(player);
  const menu = player.querySelector('details');
  const gameToggle = toggle.cloneNode(true);
  menu.querySelector('.player-actions').prepend(gameToggle);
  const status = player.querySelector('.player-status');
  let frame;
  let link;
  let changing = false;
  let statusTimer;

  function updateFullscreen() {
    const active = Boolean(document.fullscreenElement);
    for (const button of [toggle, gameToggle]) {
      button.title = active ? '退出全屏 (F)' : '进入全屏 (F)';
      button.setAttribute('aria-label', active ? '退出全屏' : '进入全屏');
      button.classList.toggle('is-fullscreen', active);
    }
  }

  function focusGame() {
    menu.open = false;
    frame.contentWindow.focus();
  }

  async function toggleFullscreen() {
    if (changing) return;
    changing = true;
    try {
      if (document.fullscreenElement) await document.exitFullscreen();
      else await document.documentElement.requestFullscreen();
    } catch {
      const message = '无法切换全屏，请检查浏览器的全屏权限。';
      if (!frame) return announce(message);
      status.textContent = message;
      clearTimeout(statusTimer);
      statusTimer = setTimeout(() => { status.textContent = ''; }, 4000);
    } finally {
      changing = false;
      if (frame) focusGame();
    }
  }

  function handleKey(event) {
    if (!fullscreenKey(event) || document.querySelector('#delete-dialog[open]')) return;
    event.preventDefault();
    event.stopImmediatePropagation();
    if (!event.repeat) toggleFullscreen();
  }

  toggle.addEventListener('click', toggleFullscreen);
  gameToggle.addEventListener('click', toggleFullscreen);
  document.addEventListener('fullscreenchange', updateFullscreen);
  window.addEventListener('keydown', handleKey, true);
  updateFullscreen();

  function openGame(launch) {
    link = launch;
    music?.setPlayingGame(true);
    shell.inert = true;
    player.hidden = false;
    frame = document.createElement('iframe');
    frame.title = link.closest('.game-card').querySelector('.card-title').textContent;
    frame.allow = 'fullscreen; autoplay; gamepad';
    frame.src = link.href;
    frame.addEventListener('load', () => {
      if (!frame?.contentDocument) return;
      // A game's own home link should never open a second library in the frame.
      if (frame.contentWindow.location.pathname === '/') return returnToLibrary();
      // Keyboard events inside a frame do not bubble to the parent window.
      frame.contentWindow.addEventListener('keydown', handleKey, true);
      frame.contentWindow.addEventListener('pointerdown', () => { menu.open = false; }, true);
      focusGame();
    });
    player.prepend(frame);
    focusGame();
  }

  function closeGame() {
    frame.remove();
    frame = null;
    menu.open = false;
    player.hidden = true;
    status.textContent = '';
    shell.inert = false;
    link.closest('.game-card').focus({ preventScroll: true });
    music?.setPlayingGame(false);
  }

  function returnToLibrary() {
    // The frame is new on each launch. Skip any routes it added, then let
    // popstate close it once the browser restores the library entry.
    const routes = frame.contentDocument ? frame.contentWindow.navigation?.currentEntry?.index : 0;
    history.go(-1 - Math.max(0, routes ?? 0));
  }

  menu.addEventListener('toggle', () => {
    if (!menu.open && frame && menu.contains(document.activeElement)) focusGame();
  });
  menu.querySelector('.return-library').addEventListener('click', returnToLibrary);
  window.addEventListener('popstate', () => {
    const href = history.state?.portalGame;
    if (frame && link.href !== href) closeGame();
    if (!frame && href) {
      const launch = [...library.querySelectorAll('.launch')].find(item => item.href === href);
      if (launch) openGame(launch);
    }
  });

  // A reload starts in the library. Forward navigation can reopen an existing game.
  if (history.state?.portalGame) history.replaceState(null, '');
  return launch => {
    history.pushState({ portalGame: launch.href }, '');
    openGame(launch);
  };
}
