"""Build API Demo separately and serve local links for the catalog and individual demos."""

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

from preview_server import HOST, preview_base


SERVER = Path(__file__).with_name('preview_server.py').resolve()
CLEAN_APIDEMO = Path(__file__).resolve().parents[2] / 'brief-make/scripts/clean_apidemo.py'


def revision(workspace, briefs):
    app = briefs / 'apidemo'
    engine = workspace / 'Templates/project/packages/engine2d'
    digest = hashlib.sha256()
    for script in (SERVER, Path(__file__).resolve()):
        digest.update(hashlib.sha256(script.read_bytes()).digest())
    files = [briefs / 'briefs.json', *briefs.glob('*.webp')]
    files.extend([app / 'pubspec.yaml', app / 'pubspec.lock', engine / 'pubspec.yaml'])
    for directory in (app / 'lib', app / 'web', app / 'hook', app / 'assets',
                      engine / 'lib', engine / 'shaders'):
        files.extend(p for p in directory.rglob('*') if p.is_file() and p.name != '.DS_Store')
    for path in sorted(files):
        digest.update(os.fsencode(path.relative_to(workspace)))
        digest.update(hashlib.sha256(path.read_bytes()).digest())
    return digest.hexdigest()


def build(app, output):
    subprocess.run([
        'flutter', 'build', 'web', '--release', '--no-web-resources-cdn',
        '--output', str(output), '-t', 'lib/main.dart',
    ], cwd=app, check=True)

    # Flutter Web resolves assets/../<name> at the root of the Web build.
    manifest = output / 'briefs.json'
    catalog = json.loads(manifest.read_text(encoding='utf-8'))
    for entry in catalog.values():
        name = entry['screenshotPath']
        if not re.fullmatch(r'[a-zA-Z0-9_-]+\.webp', name) or not (output / name).is_file():
            raise ValueError(f'Preview image missing from the bundle. Check briefs.json and pubspec.yaml: {name}')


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


def preview(workspace, briefs):
    base = preview_base(workspace)
    base.mkdir(parents=True, exist_ok=True)
    # Serialize discovery and build so simultaneous requests share one server.
    with (base / 'startup.lock').open('a+b') as lock:
        if os.name == 'nt':
            import msvcrt
            lock.seek(0)
            msvcrt.locking(lock.fileno(), msvcrt.LK_LOCK, 1)
        else:
            import fcntl
            fcntl.flock(lock, fcntl.LOCK_EX)
        version = revision(workspace, briefs)
        for run in base.glob('preview-*'):
            current = probe(run, version)
            if current:
                return current

        run = Path(tempfile.mkdtemp(prefix='preview-', dir=base))
        process = None
        try:
            build(briefs / 'apidemo', run / 'web')
            # The validated Web output is independent of the Flutter project.
            # Keep the startup lock through cleanup so another build cannot race it.
            subprocess.run([sys.executable, '-B', str(CLEAN_APIDEMO)], cwd=workspace, check=True)
            process = subprocess.Popen(
                [sys.executable, '-B', str(SERVER), version, str(workspace)], cwd=run,
                stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL, start_new_session=True,
            )
            deadline = time.monotonic() + 10
            while time.monotonic() < deadline and process.poll() is None:
                current = probe(run, version)
                if current:
                    return current
                time.sleep(0.1)
            raise RuntimeError('Could not start the local preview server')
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
    target.add_argument('--all', action='store_true', help='Show the demo catalog')
    target.add_argument('--demo', nargs='+', metavar='KEY', help='One or more effect keys')
    parser.add_argument('--workspace', type=Path, default=Path.cwd(), help='Repository root')
    args = parser.parse_args()
    workspace = args.workspace.resolve()
    briefs = workspace / 'Templates/style/catalog/briefs'
    catalog = json.loads((briefs / 'briefs.json').read_text(encoding='utf-8'))
    keys = [
        key for key, item in catalog.items()
        if re.fullmatch(r'[a-zA-Z0-9_-]+', key)
        and item.get('codePath') == f'apidemo/lib/{key}/main.dart'
        and (briefs / item['codePath']).is_file()
    ]
    for key in args.demo or []:
        if key not in keys:
            parser.error(f'No runnable demo found for {key}')

    url, pid, web = preview(workspace, briefs)
    print(f'Local server PID {pid}, directory {web}')
    if args.all:
        print(url)
    else:
        for key in dict.fromkeys(args.demo):
            print(f'{key}  {url}?{urlencode({"demo": key})}')


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, RuntimeError, subprocess.CalledProcessError) as error:
        sys.exit(f'Could not start the demo preview: {error}')
