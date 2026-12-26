// Loaded before Flutter. Only the Toy build includes this bridge.
(() => {
  const listeners = new Set();
  let latest, unsubscribe, connected = false, suspended = false;
  let safetySupport;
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

  async function supports(toy, method) {
    if (typeof toy?.[method] !== 'function') return false;
    try {
      return await toy.isSupport(method) === true;
    } catch {
      return false;
    }
  }

  function connect() {
    if (!window.toy || connected || suspended) return;
    connected = true;
    // A capability probe only. Never submit test text on behalf of a player.
    safetySupport = supports(window.toy, 'checkInputSafety');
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
    safetySupport = undefined;
    unsubscribe?.();
    unsubscribe = undefined;
  });
  window.addEventListener('pageshow', () => {
    suspended = false;
    connect();
  });

  // Share the async SDK load with the foreground. A failed container query
  // (e.g. on desktop) says nothing about other SDK methods.
  let loading;
  if (window.toy) {
    connect();
  } else {
    const sdk = document.createElement('script');
    sdk.src = 'https://s1.hdslb.com/bfs/seed/toy/app/sdk/toy-sdk.js';
    sdk.async = true;
    loading = new Promise(resolve => {
      // Only bound the wait for the script. The first submission may require
      // user consent, so never time out and retry an in-flight write here.
      const timer = setTimeout(resolve, 10000);
      sdk.onload = sdk.onerror = () => {
        clearTimeout(timer);
        resolve();
        connect();
      };
    });
    document.head.appendChild(sdk);
  }

  async function call(methods, method, params) {
    // Opening pages and checkout requires the original click's user activation.
    if (!window.toy && method !== 'openChargePanel' && method !== 'navigate') await loading;
    const toy = window.toy;
    if (!toy || suspended) return {error: 'unavailable'};
    if (!methods.has(method) || typeof toy[method] !== 'function') {
      return {error: 'unsupported'};
    }
    return invoke(() => method === 'getAuthorRelation' ? toy[method]() : toy[method](params));
  }

  async function invoke(request) {
    try {
      return {data: await request()};
    } catch (error) {
      // Error properties are not enumerable. Preserve them for Dart callers.
      return {
        error: error?.type || 'unknown',
        code: error?.code,
        ...(error?.llmCode ? {llmCode: error.llmCode} : {}),
        message: error?.message || String(error),
      };
    }
  }

  const textMethods = new Set(['checkInputSafety', 'llmChat']);
  window.sakuraToyText = async (method, params) => {
    if (!window.toy) await loading;
    const toy = window.toy;
    if (!toy || suspended) return {error: 'unavailable'};
    const ability = method === 'isSupport' ? params?.ability : method;
    if (!textMethods.has(ability)) return {error: 'unsupported'};
    const safety = ability === 'checkInputSafety';
    const supported = await (safety ? (safetySupport ??= supports(toy, ability))
                                    : supports(toy, ability));
    if (window.toy !== toy || suspended) return {error: 'unavailable'};
    if (safety && !supported) safetySupport = undefined;
    if (method === 'isSupport') return {data: supported};
    if (!supported) return {error: 'unsupported'};
    return invoke(() => safety ? toy.checkInputSafety(params) : toy.llmChat(params));
  };

  const rankMethods = new Set([
    'submitScore', 'getRankList', 'getRankInfo', 'getMyRank', 'clearScore',
  ]);
  window.sakuraToyRank = (method, params) => call(rankMethods, method, params);

  const interactionMethods = new Set(['getAuthorRelation', 'getVideoUserActions', 'navigate']);
  window.sakuraToyInteraction = async (method, params) => {
    if (method === 'navigate') {
      const {type, id} = params ?? {};
      if (typeof id !== 'string' || !(
        (type === 'space' && /^[1-9]\d{0,19}$/.test(id)) ||
        (type === 'video' && /^BV1[0-9A-Za-z]{9}$/.test(id))
      )) return {error: 'invalid_param'};
      return call(interactionMethods, method, {type, id});
    }
    return call(interactionMethods, method, params);
  };

  // Arm only for a deliberate trip. A focus event alone is not a return.
  window.sakuraWatchToyReturn = listener => {
    if (suspended || typeof document === 'undefined') return null;
    let away = false;
    const leave = () => { away = true; };
    const resume = () => {
      if (!away || suspended || document.visibilityState !== 'visible') return;
      stop();
      listener();
    };
    const change = () => document.visibilityState === 'hidden' ? leave() : resume();
    const stop = () => {
      document.removeEventListener('visibilitychange', change);
      window.removeEventListener('pagehide', leave);
      window.removeEventListener('pageshow', resume);
    };
    document.addEventListener('visibilitychange', change);
    window.addEventListener('pagehide', leave);
    window.addEventListener('pageshow', resume);
    return stop;
  };

  const chargeMethods = new Set(['getChargeUnlock', 'openChargePanel']);
  window.sakuraToyCharge = (method, params) => call(chargeMethods, method, params);
  // Subscribe after the first query establishes the SDK's minPrice baseline.
  window.sakuraWatchToyCharge = listener => {
    if (suspended) return null;
    try {
      return window.toy?.onChargeUnlockChange?.(listener) ?? null;
    } catch {
      // Older hosts can still support manual queries.
      return null;
    }
  };
})();
