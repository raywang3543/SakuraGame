#!/usr/bin/env python3
"""Install the staged PNG and WebP icons for a published game."""

import argparse
from contextlib import ExitStack
from pathlib import Path
import shutil
import sys
from tempfile import TemporaryDirectory

from publish_game import ICON_FILENAMES, game_icons, is_game_slug, publication_lock, read_release_record


def install_icon(workspace, slug, staged_icons):
    web = workspace / 'GameHub/apps' / slug
    with publication_lock(workspace):
        read_release_record(workspace, slug)
        destination = game_icons(web, require_unused=True)
        with TemporaryDirectory(prefix='.install-icon-', dir=web) as staging, ExitStack() as rollback:
            for filename in ICON_FILENAMES:
                source = staged_icons / filename
                if source.is_symlink() or not source.is_file():
                    raise ValueError(f'Verified icon file missing: {source}')
                shutil.copyfile(source, Path(staging) / filename)
            # Flutter can already have its own PWA icons in this directory.
            if not destination.exists():
                destination.mkdir()
                rollback.callback(destination.rmdir)
            for filename in ICON_FILENAMES:
                target = destination / filename
                (Path(staging) / filename).rename(target)
                rollback.callback(target.unlink)
            rollback.pop_all()
    return destination


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('slug', help='Directory name used for publication')
    parser.add_argument('staged_icons', type=Path, help='Directory containing the PNG and WebP verified in step 1')
    parser.add_argument('--workspace', type=Path, default=Path.cwd(), help='Workspace path (defaults to the current directory)')
    args = parser.parse_args()
    if not is_game_slug(args.slug):
        parser.error('Icon installation requires a valid release directory name.')
    try:
        destination = install_icon(args.workspace.resolve(), args.slug, args.staged_icons)
    except (OSError, ValueError, RuntimeError) as error:
        print(f'Icon installation failed: {error}', file=sys.stderr)
        return 1
    print(f'Installed icons in {destination}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
