#!/usr/bin/env python3
"""Validate a Piskel MCP atlas ZIP and sync one action to arts and GameAsset."""
import argparse
import json
import struct
import tempfile
from contextlib import ExitStack
from pathlib import Path
from zipfile import BadZipFile, ZipFile

ROOT = Path(__file__).resolve().parents[3]
FILES = ('sheet.png', 'sheet.json')


def read_atlas(source):
    with ZipFile(source) as archive:
        if sorted(archive.namelist()) != sorted(FILES):
            raise ValueError('Expected a Piskel format="atlas" ZIP containing only sheet.png and sheet.json')
        if any(archive.getinfo(name).file_size > limit for name, limit in
               zip(FILES, (160 * 1024**2, 2 * 1024**2))):
            raise ValueError('Atlas exceeds Piskel export limits')
        files = {name: archive.read(name) for name in FILES}

    png = files['sheet.png']
    if len(png) < 33 or not png.startswith(b'\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR'):
        raise ValueError('Invalid sheet.png header')
    width, height = struct.unpack_from('>II', png, 16)
    data = json.loads(files['sheet.json'])
    if not isinstance(data, dict):
        raise ValueError('Expected a JSON atlas object')
    meta, frames = data.get('meta'), data.get('frames')
    if not isinstance(meta, dict) or meta.get('image') != 'sheet.png':
        raise ValueError('Export with inline=false and a separate sheet.png')
    if meta.get('size') != {'w': width, 'h': height}:
        raise ValueError('Metadata dimensions differ from sheet.png')
    if not isinstance(frames, dict) or not 1 <= len(frames) <= 1024:
        raise ValueError('Expected a map of 1 to 1024 frames')
    total = 0
    for name, item in frames.items():
        rect = item.get('frame') if isinstance(item, dict) else None
        if not isinstance(rect, dict) or item.get('trimmed') or item.get('rotated'):
            raise ValueError(f'Expected a full, unrotated cell for {name}')
        x, y, w, h = (rect.get(key) for key in ('x', 'y', 'w', 'h'))
        ms = item.get('duration')
        if (any(type(v) is not int for v in (x, y, w, h, ms)) or min(w, h, ms) <= 0
                or min(x, y) < 0 or x + w > width or y + h > height):
            raise ValueError(f'Invalid rectangle or duration for {name}')
        total += ms
    return files, len(frames), total


def sync(source, project, asset, action, overwrite=False):
    for part in (asset, action):
        if not part.strip() or part in ('.', '..', '.gitkeep') or any(c in part for c in '/\\:'):
            raise ValueError(f'Expected a single directory name: {part!r}')
    files, count, total = read_atlas(source)
    project = project.resolve(strict=True)
    package = project / 'packages/GameAsset'
    if not (package / 'pubspec.yaml').is_file():
        raise ValueError(f'Missing GameAsset package: {package}')
    atlas = Path('2d/atlases') / asset / action

    # Stage both destinations before replacing any files. Never extract ZIP paths.
    with ExitStack() as stack:
        pending = []
        for dest in (project / 'arts' / atlas, package / 'assets' / atlas):
            if dest.resolve() != dest:
                raise ValueError(f'Unexpected symlink in destination: {dest}')
            dest.mkdir(parents=True, exist_ok=True)
            stage = Path(stack.enter_context(tempfile.TemporaryDirectory(dir=dest)))
            for name, contents in files.items():
                target = dest / name
                if target.is_symlink() or (target.exists() and not target.is_file()):
                    raise ValueError(f'Invalid destination: {target}')
                if target.exists() and target.read_bytes() == contents:
                    continue
                if target.exists() and not overwrite:
                    raise ValueError(f'Check existing file before using --overwrite: {target}')
                (stage / name).write_bytes(contents)
                pending.append((stage / name, target))
        for staged, target in pending:
            staged.replace(target)
    return atlas, count, total


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path, help='ZIP from export_animation with format="atlas"')
    parser.add_argument('asset')
    parser.add_argument('action')
    parser.add_argument('--project', type=Path, default=ROOT / 'project')
    parser.add_argument('--overwrite', action='store_true', help='Replace changed runtime files')
    args = parser.parse_args()
    try:
        atlas, count, total = sync(args.source, args.project, args.asset, args.action, args.overwrite)
    except (BadZipFile, OSError, ValueError, RuntimeError) as error:
        parser.error(str(error))
    print(f'Synced {atlas} ({count} frames, {total} ms). Register assets/{atlas.as_posix()}/ in GameAsset flutter.assets.')


if __name__ == '__main__':
    main()
