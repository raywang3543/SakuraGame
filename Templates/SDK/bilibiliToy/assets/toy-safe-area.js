// Loaded before Flutter. Only the Toy build includes this bridge.
(() => {
  const listeners = new Set();
  let latest, unsubscribe, connected = false, suspended = false;
  let revision = 0;
  const valid = n => Number.isFinite(n) && n >= 0;

  function publish(state) {
    const area = state?.safeArea;
    if (!area || suspended) return;
    const edges = [area.left, area.top, area.right, area.bottom];
    if (!edges.every(valid)) return;
    ++revision;
    latest = edges;
    for (const listener of listeners) listener(...edges);
  }

  async function refresh() {
    if (!connected || suspended) return;
    const request = ++revision;
    try {
      const state = await window.toy.getContainerState();
      // A change event may have arrived while the initial query was in flight.
      if (request === revision) publish(state);
    } catch {
      // The desktop SDK rejects container calls. Keep the browser layout.
    }
  }

  function connect() {
    if (!window.toy || connected || suspended) return;
    connected = true;
    try {
      unsubscribe = window.toy.onContainerChange(publish);
    } catch {
      // Older clients may only support the one-shot read.
    }
    refresh();
  }

  window.sakuraWatchToySafeArea = listener => {
    listeners.add(listener);
    if (latest) listener(...latest);
    return () => listeners.delete(listener);
  };
  window.addEventListener('resize', () => {
    if (!unsubscribe) refresh();
  });
  window.addEventListener('pagehide', () => {
    suspended = true;
    ++revision;
    connected = false;
    unsubscribe?.();
    unsubscribe = undefined;
  });
  window.addEventListener('pageshow', () => {
    suspended = false;
    connect();
  });

  if (window.toy) {
    connect();
  } else {
    const sdk = document.createElement('script');
    sdk.src = 'https://s1.hdslb.com/bfs/seed/toy/app/sdk/toy-sdk.js';
    sdk.async = true;
    sdk.onload = connect;
    document.head.appendChild(sdk);
  }
})();
