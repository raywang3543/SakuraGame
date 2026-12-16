"""在临时副本构建 API Demo，为列表和各独立入口提供本机链接。"""

import argparse
import hashlib
from http.client import HTTPConnection, HTTPException
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time
from urllib.parse import urlencode

from preview_server import BASE, HOST


ROOT = Path(__file__).resolve().parents[3]
BRIEFS = ROOT / 'Templates/style/catalog/briefs'
APP = BRIEFS / 'apidemo'
SERVER = Path(__file__).with_name('preview_server.py').resolve()
APP_DIRS = ('lib', 'web', 'hook', 'assets')
MANIFESTS = ('pubspec.yaml', 'pubspec.lock')


def revision():
    digest = hashlib.sha256()
    files = [SERVER, Path(__file__).resolve(), BRIEFS / 'briefs.json', *BRIEFS.glob('*.webp')]
    files.extend(APP / name for name in MANIFESTS)
    for name in APP_DIRS:
        files.extend(p for p in (APP / name).rglob('*') if p.is_file())
    for path in sorted(files):
        digest.update(os.fsencode(path.relative_to(ROOT)))
        digest.update(hashlib.sha256(path.read_bytes()).digest())
    return digest.hexdigest()


def launcher(keys):
    # The gallery's /demo/... routes are pushed at runtime. Dispatch a fresh
    # browser load to the same standalone main() used by each Flutter demo.
    imports = ["import 'main.dart' as gallery;"]
    routes = []
    for i, key in enumerate(keys):
        imports.append(f"import '{key}/main.dart' as demo{i};")
        routes.append(f"    case '{key}': demo{i}.main(); return;")
    return '\n'.join([
        *imports,
        'void main() {',
        "  switch (Uri.base.queryParameters['demo']) {",
        *routes,
        '    default: gallery.main();',
        '  }',
        '}',
    ])


def build(keys, output):
    # Keep the build hook's generated assets and Flutter caches out of apidemo.
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
        briefs = Path(tmp)
        app = briefs / 'apidemo'
        app.mkdir()
        for name in ['briefs.json', *[p.name for p in BRIEFS.glob('*.webp')]]:
            shutil.copy2(BRIEFS / name, briefs)
        for name in MANIFESTS:
            shutil.copy2(APP / name, app)
        for name in APP_DIRS:
            shutil.copytree(APP / name, app / name)
        (app / 'flutter_scene_generated').mkdir()
        entry = 'lib/brief_search.dart'
        (app / entry).write_text(launcher(keys), encoding='utf-8')
        subprocess.run([
            'flutter', 'build', 'web', '--release', '--no-web-resources-cdn',
            '--output', str(output), '-t', entry,
        ], cwd=app, check=True)


def probe(run, version):
    try:
        state = json.loads((run / 'server.json').read_text(encoding='utf-8'))
        if state['revision'] != version:
            return
        port = int(state['port'])
        connection = HTTPConnection(HOST, port, timeout=2)
        try:
            connection.request('HEAD', '/')
            response = connection.getresponse()
            if response.status == 200 and response.getheader('X-Brief-Preview') == run.name:
                return f'http://{HOST}:{port}/', state['pid'], run / 'web'
        finally:
            connection.close()
    except (OSError, HTTPException, KeyError, TypeError, ValueError, OverflowError):
        return None


def preview(keys):
    BASE.mkdir(parents=True, exist_ok=True)
    # Serialize discovery and build so simultaneous requests share one server.
    with (BASE / 'startup.lock').open('a+b') as lock:
        if os.name == 'nt':
            import msvcrt
            lock.seek(0)
            msvcrt.locking(lock.fileno(), msvcrt.LK_LOCK, 1)
        else:
            import fcntl
            fcntl.flock(lock, fcntl.LOCK_EX)
        version = revision()
        for run in BASE.glob('preview-*'):
            current = probe(run, version)
            if current:
                return current

        run = Path(tempfile.mkdtemp(prefix='preview-', dir=BASE))
        process = None
        try:
            build(keys, run / 'web')
            process = subprocess.Popen(
                [sys.executable, '-B', str(SERVER), version], cwd=run,
                stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL, start_new_session=True,
            )
            deadline = time.monotonic() + 10
            while time.monotonic() < deadline and process.poll() is None:
                current = probe(run, version)
                if current:
                    return current
                time.sleep(0.1)
            raise RuntimeError('本机预览服务未能启动')
        except BaseException:
            if process is not None and process.poll() is None:
                process.terminate()
                process.wait()
            if run.exists():
                shutil.rmtree(run)
            raise


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    target = parser.add_mutually_exclusive_group(required=True)
    target.add_argument('--all', action='store_true', help='演示库列表')
    target.add_argument('--demo', nargs='+', metavar='KEY', help='一个或多个效果键')
    args = parser.parse_args()
    catalog = json.loads((BRIEFS / 'briefs.json').read_text(encoding='utf-8'))
    keys = [
        key for key, item in catalog.items()
        if re.fullmatch(r'[a-zA-Z0-9_-]+', key)
        and item.get('codePath') == f'apidemo/lib/{key}/main.dart'
        and (BRIEFS / item['codePath']).is_file()
    ]
    for key in args.demo or []:
        if key not in keys:
            parser.error(f'未找到可运行的演示入口 {key}')

    url, pid, web = preview(keys)
    print(f'本机服务 PID {pid}，目录 {web}')
    if args.all:
        print(url)
    else:
        for key in dict.fromkeys(args.demo):
            print(f'{key}  {url}?{urlencode({"demo": key})}')


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, RuntimeError, subprocess.CalledProcessError) as error:
        sys.exit(f'演示预览启动失败，{error}')
