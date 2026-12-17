#!/usr/bin/env python3
"""Copy one sprite-stack-make export to arts and GameAsset, excluding working files."""
import argparse
import json
import shutil
import tempfile
from contextlib import ExitStack
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
IMAGES = {'texture': 'stack.png', 'normal': 'normal.png', 'shadow': 'shadow.png'}


def runtime_files(directory):
    manifest = directory / 'stack.json'
    if manifest.is_symlink():
        raise ValueError(f'Unexpected symlink: {manifest}')
    data = json.loads(manifest.read_text(encoding='utf-8'))
    if not isinstance(data, dict) or data.get('version') != 1:
        raise ValueError(f'Expected a sprite stack v1 manifest: {manifest}')
    files = {'stack.json'}
    for field, name in IMAGES.items():
        if field != 'texture' and field not in data:
            continue
        if data.get(field) != name:
            raise ValueError(f'{manifest}: expected {field} to reference {name}')
        files.add(name)
    return files


def sync(source, project):
    source = source.resolve(strict=True)
    if not source.name or source.name == '.gitkeep' or any(c in source.name for c in '/\\:'):
        raise ValueError(f'Invalid atlas directory name: {source.name}')
    files = runtime_files(source)
    for name in files:
        path = source / name
        if path.is_symlink() or not path.is_file() or not path.stat().st_size:
            raise ValueError(f'Missing or invalid runtime file: {path}')

    project = project.resolve(strict=True)
    package = project / 'packages/GameAsset'
    if not (package / 'pubspec.yaml').is_file():
        raise ValueError(f'Missing GameAsset package: {package}')
    atlas = Path('2d/atlases') / source.name
    destinations = (project / 'arts' / atlas, package / 'assets' / atlas)

    # Check both destinations and stage all copies before replacing live files.
    with ExitStack() as stack:
        pending = []
        for dest in destinations:
            if dest.resolve() != dest or dest == source:
                raise ValueError(f'Expected a separate, non-symlink destination: {dest}')
            previous = runtime_files(dest) if (dest / 'stack.json').exists() else set()
            for name in files | previous:
                path = dest / name
                if path.is_symlink() or (path.exists() and (not path.is_file() or name not in previous)):
                    raise ValueError(f'Refusing to overwrite unrelated file: {path}')
            dest.mkdir(parents=True, exist_ok=True)
            stage = Path(stack.enter_context(tempfile.TemporaryDirectory(dir=dest)))
            for name in files:
                shutil.copyfile(source / name, stage / name)
            pending.append((stage, dest, previous - files))

        for stage, dest, stale in pending:
            for name in sorted(files - {'stack.json'}):
                (stage / name).replace(dest / name)
            (stage / 'stack.json').replace(dest / 'stack.json')
            for name in stale:
                (dest / name).unlink(missing_ok=True)
    return atlas


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path, help='Export directory named after the asset')
    parser.add_argument('--project', type=Path, default=ROOT / 'project')
    args = parser.parse_args()
    try:
        atlas = sync(args.source, args.project)
    except (OSError, ValueError) as error:
        parser.error(str(error))
    print(f'Synced {atlas}. Register assets/{atlas.as_posix()}/ in GameAsset flutter.assets.')


if __name__ == '__main__':
    main()
