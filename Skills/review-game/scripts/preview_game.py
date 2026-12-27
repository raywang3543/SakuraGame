#!/usr/bin/env python3
"""Build a Flutter web game and start a local playtest."""

import argparse
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time
from urllib.request import urlopen


HOST = '127.0.0.1'


def web_path(base_href):
    if not re.fullmatch(r'/(?:[a-zA-Z0-9_.~-]+/)*', base_href):
        raise ValueError('Preview paths must start and end with /. Use only letters, digits, dots, underscores, tildes, and hyphens in directory names.')
    parts = base_href.strip('/').split('/')
    if '.' in parts or '..' in parts:
        raise ValueError('Preview paths cannot contain . or .. directories.')
    return Path(*parts)


def build_web(app, base_href, output):
    command = ['flutter', 'build', 'web', '--release', '--no-web-resources-cdn',
               '--base-href', base_href, '--output', str(output)]
    manifest = app.parent / 'plans/manifest.json'
    if manifest.is_file():
        plan = json.loads(manifest.read_text(encoding='utf-8'))
        if not isinstance(plan, dict):
            raise ValueError(f'The planning manifest must be a JSON object: {manifest}')
        dimension = plan.get('dimension')
        if dimension is not None:
            if dimension not in ('2d', '3d'):
                raise ValueError(f'The manifest dimension must be 2d or 3d: {manifest}')
            command.extend(['--dart-define', f'GAME_DIMENSION={dimension}'])

    subprocess.run(command, cwd=app, stdin=subprocess.DEVNULL, check=True)
    index = output / 'index.html'
    if not index.is_file() or f'<base href="{base_href}">' not in index.read_text(encoding='utf-8'):
        raise RuntimeError(f'Missing build entry point or mismatched base-href: {index}')


def start_preview(web_root, base_href, log_path):
    command = [sys.executable, '-u', '-m', 'http.server', '0', '--bind', HOST,
               '--directory', str(web_root)]
    with log_path.open('wb') as log:
        process = subprocess.Popen(command, cwd=web_root, stdin=subprocess.DEVNULL,
                                   stdout=log, stderr=subprocess.STDOUT, start_new_session=True)

    try:
        deadline = time.monotonic() + 10
        while time.monotonic() < deadline and process.poll() is None:
            with log_path.open(encoding='utf-8') as log:
                startup = re.match(rf'Serving HTTP on {re.escape(HOST)} port (\d+) ', log.readline())
            if startup:
                url = f'http://{HOST}:{startup[1]}{base_href}'
                with urlopen(url, timeout=5) as response:
                    if response.status != 200:
                        raise RuntimeError(f'Preview entry point returned HTTP {response.status}')
                return url, process.pid
            time.sleep(0.1)
        raise RuntimeError(f'Preview failed to start. See {log_path}')
    except BaseException:
        process.terminate()
        process.wait()
        raise


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--workspace', type=Path, default=Path.cwd(), help='Repository root')
    parser.add_argument('--project', type=Path,
                        help='Game project root (defaults to project/)')
    parser.add_argument('--base-href', default='/', help='Browser entry path, for example /my-game/')
    args = parser.parse_args()

    try:
        relative_path = web_path(args.base_href)
        workspace = args.workspace.resolve()
        app = (args.project or workspace / 'project').resolve() / 'game'
        if not (app / 'pubspec.yaml').is_file():
            raise ValueError(f'Flutter project not found: {app / "pubspec.yaml"}')
        previews = workspace / 'Tools/Agent/review-game'
        if previews.resolve() != previews:
            raise ValueError(f'Unexpected symlink in preview path: {previews}')
        previews.mkdir(parents=True, exist_ok=True)
        run_dir = Path(tempfile.mkdtemp(prefix='preview-', dir=previews))
        web_root = run_dir / 'web'
        build_web(app, args.base_href, web_root / relative_path)
        log_path = run_dir / 'server.log'
        url, pid = start_preview(web_root, args.base_href, log_path)
    except FileNotFoundError as error:
        print(f'Missing file or command during preview setup: {error.filename}', file=sys.stderr)
        return 1
    except subprocess.CalledProcessError as error:
        print(f'Flutter web build failed with exit code {error.returncode}', file=sys.stderr)
        return 1
    except (OSError, ValueError, RuntimeError) as error:
        print(f'Could not start the preview: {error}', file=sys.stderr)
        return 1

    print(f'Preview server PID {pid}, log {log_path}')
    print(f'[Play in browser]({url})')
    return 0


if __name__ == '__main__':
    sys.exit(main())
