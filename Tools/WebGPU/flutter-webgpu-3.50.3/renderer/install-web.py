"""Install the Flutter 3.50.3 Web renderer from this patch bundle."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

from runtime import require_runtime

HERE = Path(__file__).resolve().parent
VERSION = '3.50.3'


def flutter_root():
    override = os.environ.get('FLUTTER_ROOT')
    if override:
        sdk = Path(override).expanduser().resolve()
    else:
        flutter = shutil.which('flutter')
        if not flutter:
            raise SystemExit('Flutter not found. Set FLUTTER_ROOT to the Flutter SDK directory.')
        sdk = Path(flutter).resolve().parent.parent

    print(f'Flutter SDK: {sdk}', flush=True)
    metadata = sdk / 'bin/cache/flutter.version.json'
    if not (sdk / 'bin/flutter').is_file() or not metadata.is_file():
        raise SystemExit(f'Invalid Flutter SDK at {sdk}. Check FLUTTER_ROOT and run flutter --version.')
    version = json.loads(metadata.read_text()).get('frameworkVersion')
    if version != VERSION:
        raise SystemExit(f'Expected Flutter {VERSION}, found {version} at {sdk}.')
    return sdk


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def bundle_loader(cache, engine, root):
    sources = cache / 'flutter_js/src'
    staging = root / 'flutter_js'
    shutil.copytree(sources, staging / 'src')
    changed = []
    for name in ('loader.js', 'graphite_loader.js'):
        patch = HERE / 'loader' / name
        for directory in (engine / 'flutter_js/src', sources):
            dest = directory / name
            if dest.exists() and digest(dest) != digest(patch):
                original = HERE.parent / 'originals/source' / name
                if not original.is_file() or digest(dest) != digest(original):
                    raise SystemExit(f'Local edits at {dest}')
            changed.append((patch, dest))
        shutil.copyfile(patch, staging / 'src' / name)

    # A checkout may contain esbuild for another host. Keep its node_modules intact.
    esbuild = HERE / 'node_modules/.bin/esbuild'
    try:
        subprocess.run([esbuild, '--version'], capture_output=True, check=True)
    except (OSError, subprocess.CalledProcessError):
        if not shutil.which('npm'):
            raise SystemExit('No compatible esbuild. Install Node.js and npm, then retry.')
        for name in ('package.json', 'package-lock.json'):
            shutil.copyfile(HERE / name, staging / name)
        subprocess.run(['npm', 'ci', '--ignore-scripts', '--no-audit', '--no-fund'],
                       cwd=staging, check=True)
        esbuild = staging / 'node_modules/.bin/esbuild'
    subprocess.run([esbuild, 'src/flutter.js', '--bundle', '--minify', '--target=es2020',
                    '--sourcemap=external', '--outfile=flutter.js'], cwd=staging, check=True)
    for name in ('flutter.js', 'flutter.js.map'):
        changed.append((staging / name, cache / 'flutter_js' / name))
    for name in ('graphite.js', 'graphite.wasm'):
        changed.append((HERE / 'out' / name, cache / 'canvaskit' / name))
    changed.append((HERE / 'THIRD_PARTY_LICENSES.txt', cache / 'canvaskit/graphite.LICENSE'))
    return changed


def install():
    require_runtime()
    sdk = flutter_root()
    cache = sdk / 'bin/cache/flutter_web_sdk'
    web_ui = sdk / 'engine/src/flutter/lib/web_ui'
    engine = web_ui / 'lib/src/engine/canvaskit'
    if not (cache / 'libraries.json').is_file() or not (cache / 'flutter_js/src').is_dir():
        raise SystemExit(f'Missing Web SDK at {cache}. Run flutter precache --web.')
    if not (web_ui / 'flutter_js/src/loader.js').is_file() or not engine.is_dir():
        raise SystemExit(f'Missing Flutter engine sources at {web_ui}. Check FLUTTER_ROOT.')
    expected = json.loads((HERE / 'offscreen-hashes.json').read_text())
    with tempfile.TemporaryDirectory() as temp:
        root = Path(temp).resolve()
        changed = bundle_loader(cache, web_ui, root)
        shutil.copytree(cache / 'lib', root / 'lib')
        shutil.copyfile(cache / 'libraries.json', root / 'libraries.json')
        shutil.copytree(engine, root / 'engine')
        for key, hashes in expected.items():
            dest = engine if key == 'engine' else cache / key
            work = root / key
            files = hashes['original']
            current = {name: digest(work / name) for name in files}
            if current == hashes['updated']:
                continue
            if current != hashes['original']:
                raise SystemExit(f'Unexpected SDK sources in {dest}')
            subprocess.run(['patch', '-s', '-F0', '-p0', '-i', HERE / 'offscreen.patch'],
                           cwd=work, check=True)
            if any(digest(work / n) != hashes['updated'][n] for n in files):
                raise SystemExit(f'Patch mismatch for {key}')
            changed.extend((work / name, dest / name) for name in files)
        subprocess.run(['bash', HERE / 'build-kernel.sh', root, cache.parent,
                        root.as_uri(), cache.parent.as_uri()], check=True)
        for src in (root / 'kernel').rglob('*'):
            if src.is_file():
                changed.append((src, cache / src.relative_to(root)))
        for src, _ in changed:
            if not src.is_file():
                raise SystemExit(f'Missing patch file: {src}')
        for src, dst in changed:
            if not dst.exists() or digest(src) != digest(dst):
                shutil.copyfile(src, dst)


if __name__ == '__main__':
    argparse.ArgumentParser(description=__doc__, epilog='Set FLUTTER_ROOT to override '
                            'the SDK detected from PATH.').parse_args()
    install()
