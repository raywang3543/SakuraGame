"""Toy-only Flutter Web entry, SDK adapters and hosted asset preparation."""

import base64
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent
BRIDGE = ROOT / 'assets/toy-safe-area.js'
BUILD_OPTIONS = ('--no-web-resources-cdn', '--dart-define=BILIBILI_TOY=true')


def stage_dart(app):
    """Install the adapter in the disposable Flutter build copy only."""
    target = app / 'lib/toy'
    target.mkdir(parents=True, exist_ok=True)
    for name in ('safe_area.dart', 'watch_stub.dart', 'watch_web.dart',
                 'leaderboard.dart', 'rank_stub.dart', 'rank_web.dart',
                 'charge.dart', 'charge_stub.dart', 'charge_web.dart'):
        source = ROOT / 'lib/toy' / name
        data = source.read_bytes()
        path = target / name
        # 旧版 toy-source.patch 可能已经带有 SDK，不能静默覆盖游戏定制。
        if path.exists() and path.read_bytes() != data:
            raise ValueError(f'发布副本中的 lib/toy/{name} 与 {source} 不一致，'
                             '请先合并定制改动并移除补丁中的旧 SDK 文件。')
        path.write_bytes(data)


def prepare_entry(html):
    if any(token in html for token in ('sakuraWatchToySafeArea', 'sakuraToyRank',
                                       'sakuraToyCharge', 'sakuraWatchToyCharge', 'toy-sdk.js')):
        raise ValueError('网页已有 Toy SDK，请先合并为打包脚本统一接入，避免重复订阅。')
    viewport = re.compile(r"""<meta\s+[^>]*?\bname\s*=\s*["']viewport["'][^>]*>""", re.I)
    if not viewport.search(html):
        html = re.sub(r'</head>', '<meta name="viewport" content="width=device-width, '
                      'initial-scale=1, viewport-fit=cover">\n</head>', html, count=1, flags=re.I)
    else:
        def fit(match):
            tag = match[0]
            if re.search(r'viewport-fit\s*=', tag, re.I):
                return re.sub(r'viewport-fit\s*=\s*[\w-]+', 'viewport-fit=cover', tag, flags=re.I)
            return re.sub(r"""(content\s*=\s*["'][^"']*)""", r'\1, viewport-fit=cover', tag, flags=re.I)
        html = viewport.sub(fit, html)
    script = '<script>\n' + BRIDGE.read_text(encoding='utf-8') + '</script>\n'
    return re.sub(r'</head>', lambda _: script + '</head>', html, count=1, flags=re.I)


def finish_toy_web(folder):
    index = folder / 'index.html'
    html = index.read_text(encoding='utf-8')
    if 'sakuraWatchToySafeArea' not in html or b'sakuraWatchToySafeArea' not in (folder / 'main.dart.js').read_bytes():
        raise ValueError('Toy 构建缺少安全区接入。请在独立发布副本中用 ToySafeArea 包裹交互层，'
                         '参见 Templates/SDK/bilibiliToy/example/main.dart 和 release-game 技能。')
    # The Toy host serves the entry in a subdirectory, including previews.
    html = re.sub(r"""<base\s+href=["'][^"']*["']\s*/?>""", '', html, flags=re.I)
    index.write_text(html, encoding='utf-8')
    if index.stat().st_size > 1024 * 1024:
        raise ValueError('Bilibili Toy 的 index.html 超过 1 MB，请将内联资源拆到独立文件。')
    for name in ('.last_build_id', '.build-deployment.json', 'toy.yaml'):
        (folder / name).unlink(missing_ok=True)
    for name in ('.gitkeep', '.gitignore', '.DS_Store'):
        for path in folder.rglob(name):
            path.unlink()

    # Toy returns 404 for .shaderbundle. Keep the byte length of Flutter's
    # length-prefixed manifest entries unchanged, including the Web base64 copy.
    assets = folder / 'assets'
    before, after = b'.shaderbundle', b'.compiled.bin'
    bundles = list(assets.rglob('*.shaderbundle'))
    if not bundles:
        return
    for path in bundles:
        new = path.with_suffix(after.decode())
        if new.exists():
            raise ValueError(f'Toy 着色器文件名冲突：{new}')
        path.rename(new)
    for path in assets.rglob('*.json'):
        if 'flutter_scene_generated' in path.parts:
            path.write_bytes(path.read_bytes().replace(before, after))
    binary = assets / 'AssetManifest.bin'
    if binary.is_file():
        binary.write_bytes(binary.read_bytes().replace(before, after))
    manifest = assets / 'AssetManifest.bin.json'
    if manifest.is_file():
        raw = base64.b64decode(json.loads(manifest.read_bytes()), validate=True)
        data = base64.b64encode(raw.replace(before, after)).decode()
        manifest.write_text(json.dumps(data), encoding='utf-8')
