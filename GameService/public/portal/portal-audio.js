const volume = 0.35;
const fadeSeconds = 0.6;
const focusDelay = 250;
const muteKey = 'portal.musicMuted';

export function initPortalAudio(library) {
  const button = document.querySelector('#music-toggle');
  if (!window.AudioContext || !library.querySelector('[data-bgm]')) return;

  let context;
  let selected;
  let timer;
  let pending;
  let current;
  let outgoing;
  let muted = false;
  let away = false;
  let playingGame = false;
  try {
    muted = localStorage.getItem(muteKey) === 'true';
  } catch {
    // Storage can be disabled in an embedded browser.
  }

  function updateButton() {
    const blocked = !muted && context && context.state !== 'running' && !away && !document.hidden;
    button.setAttribute('aria-pressed', String(!muted && !blocked));
    button.title = muted || blocked ? '开启游戏库音乐' : '关闭游戏库音乐';
  }

  function fadeOut() {
    if (!current) return;
    // Limit a chain of interrupted transitions to two live sources.
    outgoing?.stop();
    const { source, gain } = current;
    current = null;
    outgoing = source;
    const now = context.currentTime;
    const from = gain.value;
    gain.cancelScheduledValues(now);
    gain.setValueAtTime(from, now);
    gain.linearRampToValueAtTime(0, now + fadeSeconds);
    source.stop(now + fadeSeconds);
  }

  function play(url, buffer) {
    fadeOut();
    const source = context.createBufferSource();
    const level = context.createGain();
    source.buffer = buffer;
    source.loop = true;
    source.connect(level).connect(context.destination);
    source.onended = () => {
      source.disconnect();
      level.disconnect();
      if (outgoing === source) outgoing = null;
    };
    const now = context.currentTime;
    level.gain.setValueAtTime(0, now);
    level.gain.linearRampToValueAtTime(volume, now + fadeSeconds);
    source.start(now);
    current = { source, gain: level.gain, url };
  }

  async function switchTrack() {
    timer = null;
    const url = selected?.dataset.bgm;
    if (!url) return fadeOut();
    if (url === current?.url) return;

    const request = new AbortController();
    pending = request;
    try {
      const response = await fetch(url, { signal: request.signal });
      if (!response.ok) throw new Error('Music unavailable');
      const buffer = await context.decodeAudioData(await response.arrayBuffer());
      // Aborting fetch cannot cancel a decode already in progress.
      if (!request.signal.aborted) play(url, buffer);
    } catch {
      if (!request.signal.aborted) fadeOut();
    } finally {
      if (pending === request) pending = null;
    }
  }

  function cancelSwitch() {
    clearTimeout(timer);
    timer = null;
    pending?.abort();
    pending = null;
  }

  function schedule() {
    updateButton();
    if (muted || playingGame || away || document.hidden || context?.state !== 'running') return;
    if (!timer && !pending && current?.url !== selected?.dataset.bgm) {
      timer = setTimeout(switchTrack, focusDelay);
    }
  }

  function resume() {
    if (muted || playingGame || away || document.hidden) return;
    if (!context) {
      try {
        context = new AudioContext();
      } catch {
        button.hidden = true;
        return;
      }
      context.onstatechange = schedule;
    } else if (context.state !== 'running') {
      context.resume().catch(updateButton);
    }
    schedule();
  }

  function pause() {
    cancelSwitch();
    context?.suspend().catch(() => {});
  }

  function select(card) {
    if (selected === card) return;
    selected = card;
    cancelSwitch();
    // Never resume the previous card after changing games while muted.
    if (muted || playingGame || away || document.hidden || context?.state === 'suspended') {
      current?.source.stop();
      outgoing?.stop();
      current = outgoing = null;
    }
    if (!context && card?.dataset.bgm) resume();
    else schedule();
  }

  library.addEventListener('focusin', event => {
    const card = event.target.closest('.game-card');
    if (card) select(card);
  });
  button.hidden = false;
  updateButton();
  button.addEventListener('click', () => {
    muted = button.getAttribute('aria-pressed') === 'true';
    try {
      localStorage.setItem(muteKey, String(muted));
    } catch {
      // The setting still applies for this visit.
    }
    if (muted) pause();
    else resume();
    updateButton();
  });
  // A browser may require a trusted gesture before starting the audio clock.
  function unlock(event) {
    if (context && context.state !== 'running' && !button.contains(event.target)) resume();
  }
  document.addEventListener('keydown', unlock);
  document.addEventListener('pointerup', unlock);
  document.addEventListener('click', unlock);
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) pause();
    else resume();
  });
  window.addEventListener('pagehide', () => {
    away = true;
    pause();
  });
  window.addEventListener('pageshow', () => {
    if (!away) return;
    away = false;
    if (selected) resume();
  });
  select(document.activeElement?.closest('.game-card'));
  return {
    setPlayingGame(playing) {
      playingGame = playing;
      if (playing) pause();
      else if (selected) resume();
    },
    removed(card) {
      if (selected === card) select(null);
      if (!library.querySelector('[data-bgm]')) button.hidden = true;
    },
  };
}
