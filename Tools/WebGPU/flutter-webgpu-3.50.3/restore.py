"""Install the Web renderer and Scene patches into the selected toolchain."""
import argparse
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys

from renderer.runtime import require_runtime

ROOT = Path(__file__).resolve().parent
SCENE = Path('scene3d-0.25.0')
TINT_SOURCE = SCENE / 'lib/src/generated_assets/tint_binary.dart'
# Allow an upgrade only from the exact earlier patch with the fixed Tint path.
LEGACY_TINT_SHA256 = '6953971aa95a25490bbe156a977361f774126b681778516606875465f2338041'
MAC_TINT_SHA256 = 'f4717167c607d2f1f065f396d493de38d84684746b917ca5aa7eb4db0ad08ce5'


def scene_updates(cache):
    for src in sorted((ROOT / 'scene').rglob('*.dart')):
        name = src.relative_to(ROOT / 'scene')
        dest = cache / name
        if not dest.is_file():
            package, version = name.parts[0].rsplit('-', 1)
            raise SystemExit(f'Missing {dest}. Check PUB_CACHE and run '
                             f'dart pub cache add {package} --version {version}.')
        current = dest.read_bytes()
        if current == src.read_bytes():
            continue
        legacy = name == TINT_SOURCE and hashlib.sha256(current).hexdigest() == LEGACY_TINT_SHA256
        if not legacy and current != (ROOT / 'originals' / name).read_bytes():
            raise SystemExit(f'Local edits at {dest}')
        yield src, dest


def main():
    require_runtime()
    pub = Path(os.environ.get('PUB_CACHE') or '~/.pub-cache').expanduser().resolve()
    cache = pub / 'hosted/pub.dev'
    print(f'Pub cache: {pub}', flush=True)
    writes = list(scene_updates(cache))
    tint = ROOT / 'tint'
    target = cache / SCENE / 'tool/flutter_scene_tint-macos-universal'
    install_tint = sys.platform == 'darwin' and tint.is_file()
    if install_tint:
        if hashlib.sha256(tint.read_bytes()).hexdigest() != MAC_TINT_SHA256:
            raise SystemExit(f'Unexpected Tint binary at {tint}')
        if target.exists():
            if hashlib.sha256(target.read_bytes()).hexdigest() != MAC_TINT_SHA256:
                raise SystemExit(f'Local edits at {target}')
        else:
            writes.append((tint, target))

    renderer = subprocess.run([sys.executable, ROOT / 'renderer/install-web.py'])
    if renderer.returncode:
        raise SystemExit(renderer.returncode)
    for src, dest in writes:
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(src, dest)
    if install_tint:
        target.chmod(target.stat().st_mode | 0o100)
    print('Flutter WebGPU and Scene patches installed.')


if __name__ == '__main__':
    argparse.ArgumentParser(description=__doc__, epilog='Set FLUTTER_ROOT and PUB_CACHE '
                            'to override the SDK and package cache.').parse_args()
    main()
