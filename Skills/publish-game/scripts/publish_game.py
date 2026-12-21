#!/usr/bin/env python3
"""Build and publish a local Flutter game to GameHub."""

import argparse
from contextlib import ExitStack, contextmanager
import json
import os
from pathlib import Path
import re
import shutil
import stat
import subprocess
import sys
import tempfile
from uuid import UUID

from web_metadata import set_web_metadata


MARKER = '.build-deployment.json'
GAME_TYPES = ('2d', '3d')
ICON_FILENAMES = ('icon.png', 'icon.webp')
WEB_AUDIO_ROOT = Path('assets/packages/game_asset/assets/shared/audio')


def validate_main_bgm(name, output=None):
    if not isinstance(name, str) or not re.search(r'\.(mp3|wav|ogg)\Z', name, re.I):
        raise ValueError('mainBgm must be a relative path to an MP3, WAV, or OGG file.')
    if any(not re.fullmatch(r'[\w-][\w. -]*', part) for part in name.split('/')):
        raise ValueError(f'Invalid mainBgm path: {name}')
    if output is not None:
        track = output.resolve() / WEB_AUDIO_ROOT / name
        if not track.is_file() or track.resolve() != track or not track.stat().st_size:
            raise ValueError(f'Missing or invalid mainBgm in build output: {track}')


def is_game_slug(slug):
    return bool(re.fullmatch(r'[a-z][a-z0-9-]*', slug)) and slug != 'icons'


def read_metadata(path):
    try:
        value = json.loads(path.read_text(encoding='utf-8'))
    except (OSError, ValueError) as error:
        raise ValueError(f'Could not read metadata: {path}') from error
    if not isinstance(value, dict):
        raise ValueError(f'Metadata must be a JSON object: {path}')
    return value


def read_product_index(path):
    if path.is_symlink():
        raise ValueError(f'The archive index cannot be a symlink: {path}')
    return read_metadata(path) if path.exists() else {}


def require_new_game(index, slug, game_id):
    if slug in index.values():
        raise ValueError(f'Slug already registered: {slug}')
    if any(registered.lower() == game_id for registered in index):
        raise ValueError(f'Game ID already registered: {game_id}')


def require_unused_path(path):
    if path.exists() or path.is_symlink():
        raise ValueError(f'Target path already in use: {path}')


def require_available_release(workspace, slug, game_id):
    product = workspace / 'Products'
    require_new_game(read_product_index(product / 'index.json'), slug, game_id)
    for root in (workspace / 'GameHub/apps', product):
        require_unused_path(root / slug)


def game_icons(web, *, require_unused=False):
    icons = web / 'icons'
    if icons.is_symlink() or (icons.exists() and not icons.is_dir()):
        raise ValueError(f'Invalid game icon directory: {icons}')
    if require_unused:
        for filename in ICON_FILENAMES:
            require_unused_path(icons / filename)
    return icons


def write_atomic(path, content):
    with tempfile.TemporaryDirectory(prefix='.publish-write-', dir=path.parent) as temporary:
        staged = Path(temporary) / path.name
        staged.write_bytes(content)
        if path.exists():
            staged.chmod(stat.S_IMODE(path.stat().st_mode))
        staged.replace(path)


def json_bytes(data):
    return (json.dumps(data, indent=2, ensure_ascii=False) + '\n').encode('utf-8')


def find_project(workspace):
    project = workspace / 'project'
    if project.is_symlink():
        raise ValueError(f'The working project cannot be a symlink: {project}')
    app = project / 'game'
    legacy = not (app / 'pubspec.yaml').is_file()
    if legacy:
        app = project / 'apps/game'
        if not (project / 'pubspec.yaml').is_file() or not (app / 'pubspec.yaml').is_file():
            raise ValueError('Flutter game project missing. Use create-game to create project/game first.')

    return app, legacy


def read_deployment_file(record, slug):
    if record.is_symlink() or not record.is_file():
        raise ValueError(f'Missing or invalid release record: {record}')
    metadata = read_metadata(record)
    if metadata.get('name') != slug:
        raise ValueError(f'Slug mismatch in release record: {record}')
    return metadata


def read_release_record(workspace, slug):
    destination = workspace / 'GameHub/apps' / slug
    if destination.is_symlink() or not (destination / 'index.html').is_file():
        raise ValueError(f'No usable release build found: {destination}')
    draft = workspace / 'project' / MARKER
    published = destination / MARKER
    record = draft if draft.exists() or draft.is_symlink() else published
    return record, read_deployment_file(record, slug)


def lock_publication(lock):
    try:
        if os.name == 'nt':
            import msvcrt
            lock.seek(0)
            msvcrt.locking(lock.fileno(), msvcrt.LK_NBLCK, 1)
        else:
            import fcntl
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError as error:
        raise RuntimeError(f'Could not acquire the publication lock. Another release may be running: {error}') from error


@contextmanager
def publication_lock(workspace):
    lock_path = workspace / '.codex/publish-game.lock'
    lock_path.parent.mkdir(parents=True, exist_ok=True)
    with lock_path.open('a+b') as lock:
        lock_publication(lock)
        yield


def run(command, directory):
    print(f'Running: {" ".join(command)}', flush=True)
    subprocess.run(command, cwd=directory, stdin=subprocess.DEVNULL, check=True)


def publish(workspace, slug):
    if shutil.which('flutter') is None:
        raise ValueError('Could not find flutter. Add the Flutter SDK to PATH.')
    apps = workspace / 'GameHub/apps'
    destination = apps / slug
    with publication_lock(workspace):
        app, legacy = find_project(workspace)
        record = workspace / 'project' / MARKER
        metadata = read_deployment_file(record, slug)
        kind = metadata.get('type')
        if kind not in GAME_TYPES:
            raise ValueError(f'The type in the release record must be 2d or 3d: {record}')
        for field in ('title', 'description', 'gameId'):
            value = metadata.get(field)
            if not isinstance(value, str) or not value.strip():
                raise ValueError(f'Missing {field} in release record: {record}')
        game_id = str(UUID(metadata['gameId']))
        if game_id != metadata['gameId']:
            raise ValueError(f'The game ID in the release record must be a standard UUID: {record}')
        require_available_release(workspace, slug, game_id)
        if legacy:
            prepare = Path(__file__).resolve().parents[2] / 'implement-game/scripts/prepare_config.py'
            run([sys.executable, str(prepare), '--project', str(workspace / 'project')], workspace)

        apps.mkdir(parents=True, exist_ok=True)
        staging_dir = tempfile.TemporaryDirectory(prefix=f'.{slug}-staging-', dir=apps)
        with staging_dir as staging, ExitStack() as rollback:
            source_index = app / 'web/index.html'
            if source_index.is_symlink():
                raise ValueError(f'The web entry point cannot be a symlink: {source_index}')
            original = source_index.read_bytes()
            updated = set_web_metadata(original.decode('utf-8'), metadata['title'],
                                       metadata['description']).encode('utf-8')
            if updated != original:
                write_atomic(source_index, updated)
                rollback.callback(write_atomic, source_index, original)

            output = Path(staging) / 'web'
            base_href = f'/{slug}/'
            command = ['flutter', 'build', 'web', '--release', '--base-href', base_href,
                       '--no-web-resources-cdn', '--output', str(output),
                       '--dart-define', f'GAME_DIMENSION={kind}']
            run(command, app)
            index = output / 'index.html'
            if not index.is_file() or f'<base href="{base_href}">' not in index.read_text(encoding='utf-8'):
                raise RuntimeError('Missing index.html or web base-href does not match the release directory.')
            if 'mainBgm' in metadata:
                validate_main_bgm(metadata['mainBgm'], output)
            game_icons(output, require_unused=True)

            (output / MARKER).unlink(missing_ok=True)
            (output / '.last_build_id').unlink(missing_ok=True)
            require_unused_path(destination)
            output.rename(destination)
            rollback.pop_all()
    return destination


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('slug', help='Game URL subdirectory for this release')
    parser.add_argument('--workspace', type=Path, default=Path.cwd(), help='Workspace path (defaults to the current directory)')
    args = parser.parse_args()
    if not is_game_slug(args.slug):
        parser.error('Start the game directory name with a lowercase letter. Use only lowercase letters, digits, and hyphens. The name icons is reserved.')
    try:
        destination = publish(args.workspace.resolve(), args.slug)
    except subprocess.CalledProcessError as error:
        print(f'Build setup or compilation failed (exit code {error.returncode}). Release directory unchanged.', file=sys.stderr)
        return error.returncode if error.returncode > 0 else 1
    except (OSError, ValueError, RuntimeError) as error:
        print(f'Publication failed: {error}', file=sys.stderr)
        return 1
    print(f'Published to {destination}')
    print(f'GameHub URL: http://localhost:9000/{args.slug}/')
    return 0


if __name__ == '__main__':
    sys.exit(main())
