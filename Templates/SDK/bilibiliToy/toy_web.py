"""Toy-only Flutter Web entry, SDK adapters and hosted asset preparation."""

import base64
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent
BRIDGE = ROOT / 'assets/toy-safe-area.js'
BUILD_OPTIONS = ('--no-web-resources-cdn', '--dart-define=BILIBILI_TOY=true')


def stage_uv_assets(app):
    """Rename UV buffers before Flutter generates its length-prefixed manifests."""
    project = app.parent.parent if app.parent.name == 'apps' else app.parent
    packages = [app, *sorted((project / 'packages').glob('*/'))]
    moves = {}
    targets = set()
    for package in packages:
        assets = package / 'assets'
        files = [p for p in assets.rglob('*') if p.suffix.lower() == '.uv' and p.is_file()]
        if not files:
            continue
        prefix = Path('assets')
        if package != app:
            pubspec = (package / 'pubspec.yaml').read_text(encoding='utf-8')
            name = re.search(r'''(?m)^name:\s*['"]?(\w+)''', pubspec)
            if not name:
                raise ValueError(f'Cannot determine Flutter package name for {package}')
            prefix /= Path('packages') / name[1]
        for source in files:
            dest = source.with_suffix('.bin')
            output = prefix / dest.relative_to(package)
            if dest.exists() or output.as_posix().casefold() in targets:
                raise ValueError(f'Toy UV asset collision: {source} -> {dest}')
            targets.add(output.as_posix().casefold())
            moves[source] = (dest, output)
    if not moves:
        return {}

    # Only change asset strings, including Dart interpolation such as '$id.uv'.
    # Leave identifiers (mesh.uv), shaders and unrelated file extensions alone.
    names = {source.name for source in moves}
    literal = re.compile(r"""(['"`])([^'"`\r\n]*?\.[uU][vV])\1""")

    def update(match):
        quote, value = match.groups()
        filename = value.rsplit('/', 1)[-1]
        if filename in names or '$' in filename or filename.lower() == '.uv':
            return quote + value[:-3] + '.bin' + quote
        return match[0]

    for package in packages:
        pubspec = package / 'pubspec.yaml'
        if pubspec.is_file():
            original = text = pubspec.read_text(encoding='utf-8')
            for source, (dest, _) in moves.items():
                if source.is_relative_to(package):
                    key = re.escape(source.relative_to(package).as_posix())
                    text = re.sub(r'''(?m)(-\s+(?:path:\s*)?['"]?)''' + key + r'''(?=['"]?\s*(?:#|$))''',
                                  lambda m: m[1] + dest.relative_to(package).as_posix(), text)
            if text != original:
                pubspec.write_text(text, encoding='utf-8')
        for folder in (package / 'lib', package / 'assets', package / 'web'):
            for path in folder.rglob('*'):
                if path.suffix not in {'.dart', '.json', '.html', '.js', '.mjs'} or not path.is_file():
                    continue
                text = path.read_text(encoding='utf-8')
                if '.uv' not in text.lower():
                    continue
                updated = literal.sub(update, text)
                if text != updated:
                    path.write_text(updated, encoding='utf-8')
    for source, (dest, _) in moves.items():
        source.rename(dest)
    print(f'Toy: staged {len(moves)} UV buffers as .bin')
    return {output: dest for dest, output in moves.values()}


def verify_uv_assets(folder, staged):
    remaining = next((p for p in folder.rglob('*') if p.suffix.lower() == '.uv' and p.is_file()), None)
    if remaining:
        raise ValueError(f'Toy cannot serve .uv assets: {remaining}')
    if not staged:
        return
    assets = folder / 'assets'
    raw = (assets / 'AssetManifest.bin').read_bytes()
    encoded = (assets / 'AssetManifest.bin.json').read_text(encoding='utf-8')
    if raw != base64.b64decode(json.loads(encoded), validate=True):
        raise ValueError('Toy Flutter asset manifests disagree')
    for output, source in staged.items():
        key = output.relative_to('assets').as_posix().encode()
        path = folder / output
        if key not in raw or not path.is_file() or path.read_bytes() != source.read_bytes():
            raise ValueError(f'Missing or changed Toy UV asset: {output}')


def stage_dart(app):
    """Install the adapter in the disposable Flutter build copy only."""
    target = app / 'lib/toy'
    target.mkdir(parents=True, exist_ok=True)
    for name in ('safe_area.dart', 'watch_stub.dart', 'watch_web.dart',
                 'leaderboard.dart', 'rank_stub.dart', 'rank_web.dart',
                 'charge.dart', 'charge_stub.dart', 'charge_web.dart',
                 'interaction.dart', 'interaction_unlock.dart',
                 'interaction_stub.dart', 'interaction_web.dart',
                 'text.dart', 'text_stub.dart', 'text_web.dart'):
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
                                       'sakuraToyCharge', 'sakuraWatchToyCharge',
                                       'sakuraToyInteraction', 'sakuraWatchToyReturn',
                                       'sakuraToyText', 'toy-sdk.js')):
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


def finish_toy_web(folder, uv_assets=None):
    verify_uv_assets(folder, uv_assets)
    index = folder / 'index.html'
    html = index.read_text(encoding='utf-8')
    if 'sakuraWatchToySafeArea' not in html or b'sakuraWatchToySafeArea' not in (folder / 'main.dart.js').read_bytes():
        raise ValueError('Toy 构建缺少安全区接入。请在独立发布副本中用 ToySafeArea 包裹交互层，'
                         '参见 Templates/SDK/bilibiliToy/example/main.dart 和 release-game 技能。')
    # The bridge is required even when Dart drops unused text APIs in a game
    # without free text. Submission sites must still be reviewed individually.
    if 'sakuraToyText' not in html or 'toy.checkInputSafety(' not in html:
        raise ValueError('Toy 构建缺少必接的 checkInputSafety 桥接。请使用当前版本的 Toy SDK。')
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
