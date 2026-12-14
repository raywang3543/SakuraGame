const enter = 'cubic-bezier(0.23, 1, 0.32, 1)';
const travel = 'cubic-bezier(0.77, 0, 0.175, 1)';
// Clear the centre of the first slot before the new card grows into it.
const move = { delay: 70, duration: 175, fill: 'backwards', easing: travel };
const impact = 580;
const duration = impact + 360;

export function recordExposure(keys) {
  if (!keys.length) return false;
  try {
    // Read again when visible: another tab may have shown this release meanwhile.
    const seen = new Set(JSON.parse(localStorage.getItem('portal.seenReleases') || '[]'));
    if (seen.has(keys[0])) return false;
    for (const key of keys) seen.add(key);
    localStorage.setItem('portal.seenReleases', JSON.stringify([...seen]));
    return true;
  } catch {
    // Embedded browsers may disable storage or reject writes.
    return false;
  }
}

// Offsets stay in the grid's coordinate system even when the shell rotates 90°.
function box(card) {
  return { x: card.offsetLeft, y: card.offsetTop, width: card.offsetWidth, height: card.offsetHeight };
}

function previousLayout(library, cards, refresh) {
  const previous = new Map();
  if (cards.length < 2) return previous;
  const others = cards.slice(1);
  refresh(others);
  try {
    const bottom = library.scrollTop + library.clientHeight;
    for (const card of others) {
      const rect = box(card);
      if (rect.y >= bottom) break;
      previous.set(card, rect);
    }
  } finally {
    refresh(cards);
  }
  return previous;
}

function makeRoom(animations, card, from, to, index) {
  if (!to.width || !to.height) return;
  const dx = from.x - to.x + (from.width - to.width) / 2;
  const dy = from.y - to.y + (from.height - to.height) / 2;
  const sx = from.width / to.width;
  const sy = from.height / to.height;
  if (!dx && !dy && sx === 1 && sy === 1 && index > 3) return;
  const start = { transform: `translate(${dx}px, ${dy}px) scale(${sx}, ${sy})`, opacity: 1 };
  const end = { transform: 'none', opacity: 1 };
  // Wrap at the edge instead of travelling diagonally across other titles.
  const wraps = to.y > from.y && to.x + to.width <= from.x;
  animations.push(card.animate(wraps ? [
    start,
    { offset: 0.5, transform: `translate(${dx + from.width}px, ${dy}px) scale(${sx}, ${sy})`, opacity: 0 },
    { offset: 0.5, transform: 'translateX(-100%)', opacity: 0 },
    end,
  ] : [start, end], move));

  // Individual transforms layer the recoil over the measured layout shift.
  // Stagger the impact, not the grid itself. Stop the ripple after three beats.
  const hit = impact + 30 * Math.min(index, 2);
  const down = to.y > from.y || !dx;
  const rest = { scale: '1', translate: '0 0' };
  animations.push(card.animate([
    { ...rest, easing: travel },
    { offset: move.delay / duration, scale: '0.965', translate: '0 0', easing: enter },
    { ...rest, offset: (move.delay + move.duration) / duration },
    { ...rest, offset: (impact - 75) / duration, easing: enter },
    { offset: hit / duration, scale: '0.98', translate: down ? '0 9px' : '9px 0', easing: travel },
    { offset: (hit + 130) / duration, scale: '1.008', translate: down ? '0 -3px' : '-3px 0', easing: travel },
    rest,
  ], { duration }));

  if (sx === 1 && sy === 1) return;
  // The card surface can change aspect ratio. Counter-scale the content along
  // the same curve so that titles and cover art keep their proportions.
  const frames = Array.from({ length: 17 }, (_, i) => {
    const remaining = 1 - i / 16;
    return { transform: `scale(${1 / (1 + (sx - 1) * remaining)}, ${1 / (1 + (sy - 1) * remaining)})` };
  });
  for (const child of card.children) animations.push(child.animate(frames, move));
}

function popIn(animations, first, hasNeighbours) {
  // Scale the complete card, including its artwork, text and focus ring.
  // A non-zero initial scale keeps the transform invertible while invisible.
  const start = hasNeighbours ? move.delay + move.duration / 2 : 0;
  // Limit travel at the corners of a full-width banner, especially on phones.
  const tilt = Math.min(3, 1200 / first.offsetWidth);
  const peak = first.offsetWidth > first.offsetHeight * 1.5 ? 1.045 : 1.08;
  // Smoothstep spreads the growth over the whole interval. Finish fading
  // early so the card is already opaque when it's still thumbnail-sized.
  const growth = Array.from({ length: 21 }, (_, i) => {
    const t = i / 20;
    const progress = t * t * (3 - 2 * t);
    const width = 0.01 + (peak - 0.01) * progress;
    const height = 0.01 + (0.985 - 0.01) * progress;
    return {
      offset: (start + (impact - start) * t) / duration,
      opacity: Math.min(1, t * 6),
      transform: `rotate(${-tilt * progress}deg) scale(${width}, ${height})`,
      easing: t === 1 ? travel : 'linear',
    };
  });
  animations.push(first.animate([
    ...(hasNeighbours ? [{ ...growth[0], offset: 0 }] : []),
    ...growth,
    { offset: (impact + 145) / duration, transform: `rotate(${tilt / 2}deg) scale(0.97, 1.012)`, easing: travel },
    { offset: (impact + 265) / duration, transform: `rotate(${-tilt / 6}deg) scale(1.012, 0.996)`, easing: travel },
    { transform: 'none', opacity: 1 },
  ], { duration }));

  // The artwork is already visible during growth, then bounces independently.
  const art = first.querySelector('.card-art');
  animations.push(art.animate([
    { transform: 'translateY(4%) scale(0.9) rotate(-5deg)', easing: enter },
    { offset: 0.48, transform: 'translateY(-1%) scale(1.07) rotate(4deg)', easing: travel },
    { offset: 0.74, transform: 'translateY(1%) scale(0.965) rotate(-1.5deg)', easing: travel },
    { transform: 'none' },
  ], { delay: impact - 155, duration: 450, fill: 'backwards' }));
}

export function initReleaseAnimation(library, cards, refresh, filtered) {
  const root = document.documentElement;
  const pending = root.classList.contains('release-pending');
  const timedOut = root.classList.contains('release-static');
  if (!pending && !timedOut) return;
  const first = cards[0];
  const returning = performance.getEntriesByType('navigation')[0]?.type === 'back_forward';
  if (!first || filtered || returning || location.hash || !window.IntersectionObserver || !first.animate) {
    root.classList.remove('release-pending', 'release-static');
    return;
  }

  const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const previous = reduced || timedOut ? new Map() : previousLayout(library, cards, refresh);
  const animations = [];
  const controller = new AbortController();
  const options = { capture: true, signal: controller.signal };
  let visible = false;
  const observer = new IntersectionObserver(([entry]) => {
    visible = entry.isIntersecting;
    if (!visible) root.classList.remove('release-pending');
    show();
  });

  function finish() {
    if (controller.signal.aborted) return;
    observer.disconnect();
    controller.abort();
    root.classList.remove('release-pending', 'release-static');
    library.classList.remove('is-entering', 'entry-scrollable');
    for (const animation of animations) animation.cancel();
    animations.length = 0;
    previous.clear();
  }

  function show() {
    if (!visible || document.hidden || controller.signal.aborted) return;
    observer.disconnect();
    document.removeEventListener('visibilitychange', show);
    // A slow module load may have already revealed the static grid.
    if (!recordExposure(cards.map(card => card.dataset.releaseKey)) || timedOut) return finish();
    root.classList.remove('release-pending', 'release-static');

    const fade = [{ opacity: 0 }, { opacity: 1 }];
    if (reduced) {
      animations.push(first.animate(fade, { duration: 200, easing: enter }));
    } else {
      const moves = Array.from(previous, ([card, from]) => [card, from, box(card)]);
      if (library.scrollHeight > library.clientHeight) library.classList.add('entry-scrollable');
      moves.forEach(([card, from, to], index) => makeRoom(animations, card, from, to, index));
      popIn(animations, first, moves.length > 0);
      library.classList.add('is-entering');
    }
    document.addEventListener('visibilitychange', finish, options);
    Promise.allSettled(animations.map(animation => animation.finished)).then(finish);
  }

  observer.observe(first);
  document.addEventListener('visibilitychange', show, { signal: controller.signal });
  for (const event of ['keydown', 'pointerdown', 'click', 'input', 'wheel', 'resize', 'pagehide']) {
    window.addEventListener(event, finish, options);
  }
  return finish;
}
