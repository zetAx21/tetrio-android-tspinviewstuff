export const TETRIO_BOARD_PROBE_SCRIPT = `
(function() {
  try {
    const candidates = ['game', 'tetrio', 'app', 'tetris', 'board', 'engine', 'state'];
    const found = {};
    for (const name of candidates) {
      const value = window[name];
      if (value && typeof value === 'object') {
        found[name] = Object.keys(value).slice(0, 20);
      }
    }
    const canvases = Array.from(document.querySelectorAll('canvas')).map((c, i) => ({
      index: i,
      width: c.width,
      height: c.height,
      clientWidth: c.clientWidth,
      clientHeight: c.clientHeight,
    }));
    const payload = {
      url: location.href,
      title: document.title,
      foundGlobals: found,
      canvasCount: canvases.length,
      canvases: canvases,
      hasPixi: typeof window.PIXI !== 'undefined',
    };
    window.ReactNativeWebView.postMessage(JSON.stringify({ event: 'boardProbe', payload }));
  } catch (e) {
    window.ReactNativeWebView.postMessage(JSON.stringify({ event: 'boardProbeError', error: String(e) }));
  }
  true;
})();
`;

export function handleBoardProbeMessage(data: any): boolean {
  if (data?.event === 'boardProbe') {
    console.log('BOARD_PROBE', JSON.stringify(data.payload));
    return true;
  }
  if (data?.event === 'boardProbeError') {
    console.log('BOARD_PROBE_ERROR', data.error);
    return true;
  }
  return false;
}