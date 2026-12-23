"""Stage a locally built Flutter desktop app for a Steam client smoke test."""

import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys


def run(*args):
    subprocess.run(args, check=True)


def stage(source: Path, target: Path, dll: Path | None):
    if not source.is_dir() or source in target.parents:
        raise ValueError('Choose an existing build and a separate output location.')
    if target.exists() or target.is_symlink():
        raise ValueError(f'Output must be a new path: {target}')
    if any(source.rglob('steam_appid.txt')):
        raise ValueError('Remove steam_appid.txt. It can override the selected AppID.')
    if sys.platform == 'darwin':
        if source.suffix != '.app' or target.suffix != '.app':
            raise ValueError('Expected .app paths for both arguments.')
        if not (source / 'Contents/Frameworks/libsteam_api.dylib').is_file():
            raise ValueError('Missing Steam dylib in the Flutter build.')
        target.parent.mkdir(parents=True, exist_ok=True)
        run('ditto', source, target)
        # The outer bundle seal can be stale after an incremental Flutter build.
        # Only this disposable local copy uses an ad hoc signature without sandbox.
        entitlements = Path(__file__).resolve().parents[1] / 'example/macos/Runner/Release.entitlements'
        run('codesign', '--force', '--sign', '-', '--entitlements', entitlements, target)
        run('codesign', '--verify', '--strict', '--deep', target)
    elif sys.platform == 'win32':
        if not any(source.glob('*.exe')) or not (source / 'data').is_dir():
            raise ValueError('Expected a complete Windows runner Release directory.')
        runtime = dll or source / 'steam_api64.dll'
        if not runtime.is_file() or runtime.name.lower() != 'steam_api64.dll':
            raise ValueError('Pass --dll with the path to the official win64 steam_api64.dll.')
        shutil.copytree(source, target)
        shutil.copy2(runtime, target / 'steam_api64.dll')
    else:
        raise ValueError('Only local macOS and Windows test builds are supported.')
    print(f'Local test build: {target}')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path)
    parser.add_argument('target', type=Path)
    parser.add_argument('--dll', type=Path, default=os.getenv('STEAM_API_DLL') or None)
    args = parser.parse_args()
    try:
        stage(args.source.resolve(), args.target.absolute(), args.dll)
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        parser.error(str(error))


if __name__ == '__main__':
    main()
