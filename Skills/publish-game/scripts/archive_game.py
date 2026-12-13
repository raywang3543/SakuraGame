#!/usr/bin/env python3
"""Move the cleaned working project into Templates/product after publication."""

import argparse
from contextlib import ExitStack
from datetime import datetime, timezone
from pathlib import Path
import sys
import tempfile
import uuid

from publish_game import (
    ICON_FILENAMES,
    MARKER,
    find_project,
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


def stage_cleanup(project, app, staging, rollback):
    # Match package roots only. Runtime assets can also be named build or test.
    def raise_error(error):
        raise error

    for directory, dirs, files in project.walk(on_error=raise_error):
        package = directory in (project, app) or 'pubspec.yaml' in files
        for name in dirs + files:
            path = directory / name
            if not (
                name in {'.DS_Store', '__pycache__'}
                or (package and (name in PACKAGE_EXCLUDES or name.endswith('.iml')))
                or (path.is_relative_to(app) and path.relative_to(app).as_posix() in PLATFORM_EXCLUDES)
            ):
                continue
            if name in dirs:
                dirs.remove(name)
            saved = staging / path.relative_to(project)
            saved.parent.mkdir(parents=True, exist_ok=True)
            path.rename(saved)
            rollback.callback(saved.rename, path)


def archive(workspace, slug, game_id):
    with publication_lock(workspace):
        app, _ = find_project(workspace)
        project = workspace / 'project'
        marker = workspace / 'GameService/apps' / slug / MARKER
        record, deployment = read_release_record(workspace, slug)
        if deployment.get('gameId') != game_id:
            raise ValueError(f'游戏 ID 与发布记录不匹配：{slug}')
        for filename in ICON_FILENAMES:
            icon = workspace / 'GameService/icons' / slug / filename
            if icon.is_symlink() or not icon.is_file():
                raise ValueError(f'请先安装本次发布的图标：{icon}')

        product = workspace / 'Templates/product'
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
            raise ValueError(f'发布记录缺少发布时间：{marker}')
        index[game_id] = slug

        # Restore the project before putting excluded files back on failure.
        with (
            tempfile.TemporaryDirectory(dir=workspace, prefix='.archive-') as staging,
            ExitStack() as rollback,
        ):
            stage_cleanup(project, app, Path(staging), rollback)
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
    return destination


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('slug', help='游戏发布时使用的目录名')
    parser.add_argument('--game-id', required=True, type=uuid.UUID, help='第一步为本次发布生成的 UUID')
    parser.add_argument('--workspace', type=Path, default=Path.cwd(), help='工作区路径，默认为当前目录')
    args = parser.parse_args()
    if not is_game_slug(args.slug):
        parser.error('归档时须使用有效的游戏发布目录名。')
    game_id = str(args.game_id)
    try:
        destination = archive(args.workspace.resolve(), args.slug, game_id)
    except (OSError, ValueError, RuntimeError) as error:
        print(f'工程归档失败：{error}', file=sys.stderr)
        return 1
    print(f'已归档：{destination}')
    print(f'gameId：{game_id}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
