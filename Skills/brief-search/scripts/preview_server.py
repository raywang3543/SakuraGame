"""Serve API Demo locally. Each process manages only its own temporary build."""

from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import json
import os
from pathlib import Path
import shutil
import signal
import sys
import time


def preview_base(workspace):
    base = workspace.resolve() / 'Tools/Agent/brief-search'
    if base.resolve() != base:
        raise ValueError(f'Unexpected symlink in preview path: {base}')
    return base


HOST = '127.0.0.1'
IDLE_SECONDS = 10 * 60

# Flutter handles input locally. Send an empty request on actual interaction,
# coalescing drags and scrolls without an always-on timer in an idle tab.
ACTIVITY = """
<script>
(() => {
  let last = -Infinity;
  function active() {
    const now = performance.now();
    if (now - last < 1000 || document.hidden) return;
    last = now;
    fetch('/__brief_activity', {method: 'POST', keepalive: true}).catch(() => {});
  }
  for (const event of ['pointerdown', 'pointerup', 'keydown', 'wheel', 'visibilitychange']) {
    window.addEventListener(event, active, {capture: true, passive: true});
  }
  window.addEventListener('pointermove', e => { if (e.buttons) active(); }, true);
})();
</script>
"""


class PreviewHandler(SimpleHTTPRequestHandler):
    def send_head(self):
        self.server.last_activity = time.monotonic()
        return super().send_head()

    def end_headers(self):
        self.send_header('X-Brief-Preview', self.server.preview_id)
        self.send_header('Cache-Control', 'no-store')
        super().end_headers()

    def do_POST(self):
        if self.path != '/__brief_activity':
            self.send_error(404)
            return
        self.server.last_activity = time.monotonic()
        self.send_response(204)
        self.end_headers()


def serve(run, revision, base, port=0):
    if run.parent != base or not run.name.startswith('preview-') or run.is_symlink():
        raise ValueError('Invalid preview directory')
    web = run / 'web'
    index = web / 'index.html'
    html = index.read_text(encoding='utf-8')
    handler = partial(PreviewHandler, directory=str(web))
    server = ThreadingHTTPServer((HOST, port), handler)
    stopping = False

    def stop(*_):
        nonlocal stopping
        stopping = True

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)
    try:
        with server:
            index.write_text(html.replace('</body>', ACTIVITY + '</body>'), encoding='utf-8')
            server.preview_id = run.name
            server.timeout = 0.5
            server.last_activity = time.monotonic()
            state = dict(port=server.server_port, pid=os.getpid(), revision=revision)
            (run / 'server.json').write_text(json.dumps(state), encoding='utf-8')
            while not stopping and time.monotonic() - server.last_activity < IDLE_SECONDS:
                server.handle_request()
    finally:
        shutil.rmtree(run)


if __name__ == '__main__':
    run = Path.cwd()
    base = preview_base(Path(sys.argv[2]))
    os.chdir(base)
    serve(run, sys.argv[1], base)
