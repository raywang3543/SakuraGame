#!/usr/bin/env python3
"""Move the cleaned working project into Products after publication."""

import argparse
from contextlib import ExitStack
from datetime import datetime, timezone
import filecmp
from pathlib import Path
import sys
import tempfile
import uuid

from publish_game import (
    ICON_FILENAMES,
    MARKER,
    find_project,
    game_icons,
    is_game_slug,
    json_bytes,
    publication_lock,
    read_product_index,
    read_release_record,
    require_new_game,
    require_unused_path,
    write_atomic,
)


PACKAGE_EXCLUDES = {
    'build', 'coverage', 'test', 'tests', 'integration_test', 'test_driver',
    '.dart_tool', '.packages', '.pub', '.pub-cache', '.flutter-plugins',
    '.flutter-plugins-dependencies', '.idea', '.widget_preview',
}
PLATFORM_EXCLUDES = {
    'android/.gradle', 'android/local.properties', 'android/build', 'android/app/build',
    'android/app/debug', 'android/app/profile', 'android/app/release',
    'android/app/src/test', 'android/app/src/androidTest',
    'ios/Pods', 'ios/.symlinks', 'ios/Flutter/ephemeral', 'ios/Flutter/Generated.xcconfig',
    'ios/Flutter/flutter_export_environment.sh', 'ios/Flutter/.last_build_id',
    'macos/Pods', 'macos/Flutter/ephemeral',
    'linux/flutter/ephemeral', 'windows/flutter/ephemeral',
}


def raise_error(error):
    raise error


def final_exports(project, web):
    """Match exports to the actual GameAsset bundle, including older flat art layouts."""
    bundle = web / 'assets/packages/game_asset/assets'
    if not bundle.exists() and not bundle.is_symlink():
        return set()
    if bundle.resolve() != bundle or not bundle.is_dir():
        raise ValueError(f'Invalid release asset directory: {bundle}')

    keep = set()
    for directory, _, files in bundle.walk(on_error=raise_error):
        for name in files:
            if name.startswith('.'):
                continue
            built = directory / name
            if built.is_symlink() or not built.is_file():
                continue
            key = built.relative_to(bundle)
            if key.is_relative_to('shared/audio'):
                candidates = [project / 'audios' / key.relative_to('shared/audio')]
            else:
                # e.g. 3d/models/scenes/a.glb, models/scenes/a.glb or a.glb.
                candidates = [project.joinpath('arts', *key.parts[i:]) for i in range(len(key.parts))]
            for path in candidates:
                if path.resolve() != path or not path.is_file():
                    continue
                # Flutter can transform a shader or font while building the Web bundle.
                original = project / 'packages/GameAsset/assets' / key
                if filecmp.cmp(path, built, shallow=False) or (
                    original.resolve() == original and original.is_file()
                    and filecmp.cmp(path, original, shallow=False)
                ):
                    keep.add(path)
                    keep.update(project / parent for parent in path.relative_to(project).parents)
                    break
    return keep


def stage_cleanup(project, app, staging, rollback, web):
    # Only filter these two project roots. Runtime directories can also be named review or test.
    keep = final_exports(project, web)
    extras = staging / 'exports'
    for directory, dirs, files in project.walk(on_error=raise_error):
        package = directory in (project, app) or 'pubspec.yaml' in files
        for name in dirs + files:
            path = directory / name
            relative = path.relative_to(project)
            if relative.parts[0] in ('audios', 'arts'):
                if path in keep:
                    continue
                saved = extras / relative
            elif (
                name in {'.DS_Store', '__pycache__'}
                or (directory == project and name == 'review')
                or (package and (name in PACKAGE_EXCLUDES or name.endswith('.iml')))
                or (path.is_relative_to(app) and path.relative_to(app).as_posix() in PLATFORM_EXCLUDES)
            ):
                saved = staging / 'discard' / relative
            else:
                continue
            if name in dirs:
                dirs.remove(name)
            saved.parent.mkdir(parents=True, exist_ok=True)
            path.rename(saved)
            rollback.callback(saved.rename, path)

    if not extras.exists():
        return None
    agent = staging.parent / 'Tools/Agent'
    if agent.resolve() != agent:
        raise ValueError(f'Temporary directory cannot be a symlink: {agent}')
    agent.mkdir(parents=True, exist_ok=True)
    temporary = agent / f'{web.name}-exports-{uuid.uuid4().hex}'
    require_unused_path(temporary)
    extras.rename(temporary)
    rollback.callback(temporary.rename, extras)
    return temporary


def archive(workspace, slug, game_id):
    workspace = workspace.resolve()
    with publication_lock(workspace):
        app, _ = find_project(workspace)
        project = workspace / 'project'
        marker = workspace / 'GameHub/apps' / slug / MARKER
        record, deployment = read_release_record(workspace, slug)
        if deployment.get('gameId') != game_id:
            raise ValueError(f'Game ID does not match the release record: {slug}')
        icons = game_icons(marker.parent)
        for filename in ICON_FILENAMES:
            icon = icons / filename
            if icon.is_symlink() or not icon.is_file():
                raise ValueError(f'Install the release icon first: {icon}')

        product = workspace / 'Products'
        product.mkdir(parents=True, exist_ok=True)
        destination = product / slug
        index_path = product / 'index.json'
        index = read_product_index(index_path)
        require_new_game(index, slug, game_id)
        require_unused_path(destination)
        original_index = index_path.read_bytes() if index_path.exists() else None
        pending = record != marker
        if pending:
            require_unused_path(marker)
        elif not deployment.get('publishedAt'):
            raise ValueError(f'Release record lacks a publication timestamp: {marker}')
        index[game_id] = slug

        # Restore the project before putting excluded files back on failure.
        with (
            tempfile.TemporaryDirectory(dir=workspace, prefix='.archive-') as staging,
            ExitStack() as rollback,
        ):
            extras = stage_cleanup(project, app, Path(staging), rollback, marker.parent)
            project.rename(destination)
            rollback.callback(destination.rename, project)
            write_atomic(index_path, json_bytes(index))
            if original_index is None:
                rollback.callback(index_path.unlink)
            else:
                rollback.callback(write_atomic, index_path, original_index)

            if pending:
                archived_record = destination / MARKER
                original_record = archived_record.read_bytes()
                now = datetime.now(timezone.utc).isoformat(timespec='milliseconds')
                deployment['publishedAt'] = now.replace('+00:00', 'Z')
                write_atomic(archived_record, json_bytes(deployment))
                rollback.callback(write_atomic, archived_record, original_record)
                archived_record.rename(marker)
            rollback.pop_all()
    if extras is not None:
        print(f'Moved files that did not match published assets to: {extras}')
    return destination


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('slug', help='Directory name used for publication')
    parser.add_argument('--game-id', required=True, type=uuid.UUID, help='UUID generated for this release in step 1')
    parser.add_argument('--workspace', type=Path, default=Path.cwd(), help='Workspace path (defaults to the current directory)')
    args = parser.parse_args()
    if not is_game_slug(args.slug):
        parser.error('Archiving requires a valid release directory name.')
    game_id = str(args.game_id)
    try:
        destination = archive(args.workspace.resolve(), args.slug, game_id)
    except (OSError, ValueError, RuntimeError) as error:
        print(f'Project archive failed: {error}', file=sys.stderr)
        return 1
    print(f'Archived to {destination}')
    print(f'gameId: {game_id}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
