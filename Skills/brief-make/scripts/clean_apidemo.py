#!/usr/bin/env python3
"""Clean the demo catalog in place using archive rules while keeping it ready for development."""

import argparse
from contextlib import ExitStack
from pathlib import Path
import sys
from tempfile import TemporaryDirectory


sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'publish-game/scripts'))
from archive_game import PACKAGE_EXCLUDES, PLATFORM_EXCLUDES, raise_error


# Preserve regression tests and the build hook directory's .gitignore.
PACKAGE_CACHE = PACKAGE_EXCLUDES - {'test', 'tests', 'integration_test', 'test_driver'}
PLATFORM_CACHE = PLATFORM_EXCLUDES - {'android/app/src/test', 'android/app/src/androidTest'}


def cleanup_paths(app):
    if app.resolve() != app or not (app / 'pubspec.yaml').is_file():
        raise ValueError(f'Invalid demo path or symlink in path: {app}')
    for directory, dirs, files in app.walk(on_error=raise_error):
        package = directory == app or 'pubspec.yaml' in files
        parent = directory.relative_to(app).as_posix()
        for name in dirs + files:
            path = directory / name
            if (
                name in {'.DS_Store', '__pycache__'}
                or (package and (name in PACKAGE_CACHE or name.endswith('.iml')))
                or path.relative_to(app).as_posix() in PLATFORM_CACHE
                or (parent == 'android' and name.endswith('.iml'))
                or (parent == 'flutter_scene_generated' and name != '.gitignore')
            ):
                if name in dirs:
                    dirs.remove(name)
                yield path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run', action='store_true', help='List cleanup targets without removing them')
    parser.add_argument('--workspace', type=Path, default=Path.cwd(), help='Repository root')
    args = parser.parse_args()
    workspace = args.workspace.resolve()
    app = workspace / 'Templates/style/catalog/briefs/apidemo'
    try:
        paths = list(cleanup_paths(app))
        if args.dry_run:
            for path in paths:
                print(path.relative_to(app))
            return 0

        # Stage first and restore in reverse order if moving or verification fails.
        with TemporaryDirectory(dir=workspace, prefix='.brief-clean-') as staging, ExitStack() as rollback:
            for path in paths:
                saved = Path(staging) / path.relative_to(app)
                saved.parent.mkdir(parents=True, exist_ok=True)
                path.rename(saved)
                rollback.callback(saved.rename, path)
            if any(cleanup_paths(app)):
                raise RuntimeError('Generated files remain. Check that the demo build has stopped.')
            rollback.pop_all()
    except (OSError, ValueError, RuntimeError) as error:
        print(f'Could not clean apidemo/: {error}', file=sys.stderr)
        return 1
    print(f'Cleaned apidemo/. Removed {len(paths)} entries.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
