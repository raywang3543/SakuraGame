#!/usr/bin/env python3
"""Remove one game from the portal, its source archive, and the product index."""

import argparse
from contextlib import ExitStack
import json
from pathlib import Path
import re
import shutil
import sys
import tempfile

from publish_game import MARKER, json_bytes, publication_lock, read_metadata, read_product_index, write_atomic


class GameMissing(Exception):
    pass


class DeleteConflict(Exception):
    pass


def game_directory(root, slug):
    if root.resolve() != root:
        raise DeleteConflict('The parent path of the game directory changed. Check it and retry.')
    candidate = root / slug
    if candidate.is_symlink():
        raise DeleteConflict('The game directory is a symlink. Check it and retry.')
    if not candidate.exists():
        return None
    if not candidate.is_dir() or not any(entry.name == slug for entry in root.iterdir()):
        raise DeleteConflict('The game directory does not match the release name. Check it and retry.')
    return candidate


def delete_game(workspace, slug, game_id, index_page):
    if not slug or slug.startswith('.') or any(char in slug for char in ('/', '\\', '\0')):
        raise GameMissing('Game not found.')

    apps = workspace / 'GameHub/apps'
    product = workspace / 'Products'
    index_path = product / 'index.json'
    staged = []

    with publication_lock(workspace):
        app = game_directory(apps, slug)
        if app is None:
            raise GameMissing('This game was removed. Refresh the page.')
        entry = app / index_page
        if entry.is_symlink() or not entry.is_file():
            raise GameMissing('This game was removed. Refresh the page.')

        marker = app / MARKER
        if marker.is_symlink():
            raise DeleteConflict('The release record is a symlink. Check it and retry.')
        current_id = read_metadata(marker).get('gameId', '') if marker.exists() else ''
        if not isinstance(current_id, str) or not re.fullmatch(r'[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}', current_id, re.I):
            current_id = ''
        if current_id != game_id:
            raise DeleteConflict('The release record changed. Refresh the page and retry.')

        archive = game_directory(product, slug)
        index = read_product_index(index_path)
        registered = index.get(game_id) if game_id else None
        if registered is not None and registered != slug:
            raise DeleteConflict('The index entry does not match the game directory. Check both and retry.')
        remaining = {key: value for key, value in index.items() if value != slug}

        with ExitStack() as rollback:
            for directory in (app, archive):
                if directory is None:
                    continue
                holding = Path(tempfile.mkdtemp(prefix='.delete-game-', dir=directory.parent))
                rollback.callback(holding.rmdir)
                parked = holding / directory.name
                directory.rename(parked)
                rollback.callback(parked.rename, directory)
                staged.append(holding)
            if remaining != index:
                write_atomic(index_path, json_bytes(remaining))
            rollback.pop_all()

    cleanup_pending = False
    for holding in staged:
        try:
            shutil.rmtree(holding)
        except OSError as error:
            print(f'Could not clean up the removed game files: {error}', file=sys.stderr)
            cleanup_pending = True
    return {'cleanupPending': cleanup_pending}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--workspace', required=True, type=Path)
    parser.add_argument('--slug', required=True)
    parser.add_argument('--game-id', required=True)
    parser.add_argument('--index-page', default='index.html')
    args = parser.parse_args()
    try:
        result = delete_game(args.workspace.resolve(), args.slug, args.game_id, args.index_page)
    except GameMissing as error:
        result = {'status': 404, 'error': str(error)}
    except DeleteConflict as error:
        result = {'status': 409, 'error': str(error)}
    except RuntimeError as error:
        print(error, file=sys.stderr)
        result = {'status': 409, 'error': 'The library is publishing or archiving a game. Try again later.'}
    except (OSError, ValueError) as error:
        print(error, file=sys.stderr)
        result = {'status': 500, 'error': 'Deletion incomplete. Check the game directory and index, then retry.'}
    print(json.dumps(result, ensure_ascii=False))


if __name__ == '__main__':
    main()
