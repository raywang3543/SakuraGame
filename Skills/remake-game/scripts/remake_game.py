#!/usr/bin/env python3
"""Restore an archived game directory to project/ by gameId."""

import argparse
from contextlib import contextmanager
import json
import os
from pathlib import Path
import shutil
import sys
from tempfile import TemporaryDirectory


def find_archive(workspace, game_id):
    product = workspace / 'Products'
    index_path = product / 'index.json'
    index = json.loads(index_path.read_text(encoding='utf-8'))
    name = next((name for key, name in index.items() if key.lower() == game_id), None)
    if name is None:
        raise ValueError(f'No entry for gameId {game_id} in the archive index: {index_path}')
    if not isinstance(name, str) or not name or Path(name).name != name or name in ('.', '..'):
        raise ValueError(f'Invalid archive directory for gameId {game_id}')
    archive = product / name
    if archive.resolve() != archive:
        raise ValueError(f'Unexpected symlink in archive path: {archive}')
    return archive


@contextmanager
def working_project_lock(workspace):
    # Publishing and archiving use the same lock when accessing project/.
    path = workspace / '.codex/publish-game.lock'
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open('a+b') as lock:
        try:
            if os.name == 'nt':
                import msvcrt
                lock.seek(0)
                msvcrt.locking(lock.fileno(), msvcrt.LK_NBLCK, 1)
            else:
                import fcntl
                fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except OSError as error:
            raise RuntimeError(f'Could not lock the working project during publishing or restoration: {error}') from error
        yield


def restore(workspace, game_id):
    project = workspace / 'project'
    with working_project_lock(workspace):
        archive = find_archive(workspace, game_id)
        with TemporaryDirectory(prefix='.remake-game-', dir=workspace) as staging:
            copied_project = Path(staging) / 'project'
            shutil.copytree(archive, copied_project, symlinks=True)
            if project.is_symlink():
                project.unlink()
            elif project.exists():
                shutil.rmtree(project)
            copied_project.rename(project)
    return archive, project


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('game_id', help='Original gameId')
    parser.add_argument('--workspace', type=Path, default=Path.cwd(), help='Workspace path (defaults to the current directory)')
    args = parser.parse_args()
    game_id = args.game_id.strip().lower()
    try:
        archive, project = restore(args.workspace.resolve(), game_id)
    except (OSError, RuntimeError, ValueError) as error:
        print(f'Could not restore the project for a remake: {error}', file=sys.stderr)
        return 1

    print(f'Original gameId: {game_id}')
    print(f'Original archive: {archive}')
    print(f'Working project: {project}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
