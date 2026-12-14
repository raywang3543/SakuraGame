#!/usr/bin/env python3
"""按发布归档规则原地清理演示库，保留可继续开发的工程。"""

import argparse
from contextlib import ExitStack
from pathlib import Path
import sys
from tempfile import TemporaryDirectory


ROOT = Path(__file__).resolve().parents[3]
APP = ROOT / 'Templates/style/catalog/briefs/apidemo'
sys.path.insert(0, str(ROOT / 'Skills/publish-game/scripts'))
from archive_game import PACKAGE_EXCLUDES, PLATFORM_EXCLUDES, raise_error


# 演示库持续维护，测试源码和构建钩子目录里的 .gitignore 都需要保留。
PACKAGE_CACHE = PACKAGE_EXCLUDES - {'test', 'tests', 'integration_test', 'test_driver'}
PLATFORM_CACHE = PLATFORM_EXCLUDES - {'android/app/src/test', 'android/app/src/androidTest'}


def cleanup_paths(app):
    if app.resolve() != app or not (app / 'pubspec.yaml').is_file():
        raise ValueError(f'演示工程路径无效或经过符号链接：{app}')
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
                or (parent == 'assets/briefs' and (name == 'briefs.json' or name.endswith('.webp')))
                or (parent == 'flutter_scene_generated' and name != '.gitignore')
            ):
                if name in dirs:
                    dirs.remove(name)
                yield path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run', action='store_true', help='仅列出待清理路径')
    args = parser.parse_args()
    try:
        paths = list(cleanup_paths(APP))
        if args.dry_run:
            for path in paths:
                print(path.relative_to(APP))
            return 0

        # 和发布归档一样先暂存。移动或复查失败时按相反顺序恢复。
        with TemporaryDirectory(dir=ROOT, prefix='.brief-clean-') as staging, ExitStack() as rollback:
            for path in paths:
                saved = Path(staging) / path.relative_to(APP)
                saved.parent.mkdir(parents=True, exist_ok=True)
                path.rename(saved)
                rollback.callback(saved.rename, path)
            if any(cleanup_paths(APP)):
                raise RuntimeError('仍有生成文件，请确认演示构建已停止。')
            rollback.pop_all()
    except (OSError, ValueError, RuntimeError) as error:
        print(f'apidemo/ 清理失败：{error}', file=sys.stderr)
        return 1
    print(f'apidemo/ 已清理，共 {len(paths)} 项。')
    return 0


if __name__ == '__main__':
    sys.exit(main())
