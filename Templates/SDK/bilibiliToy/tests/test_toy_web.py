import base64
import json
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import toy_web


class ToyWebTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)

    def test_legacy_patch_can_include_identical_sdk_but_not_overwrite_customizations(self):
        app = self.root / 'game'
        toy_web.stage_dart(app)
        toy_web.stage_dart(app)
        path = app / 'lib/toy/safe_area.dart'
        path.write_text('custom')
        with self.assertRaisesRegex(ValueError, 'safe_area.dart'):
            toy_web.stage_dart(app)
        self.assertEqual(path.read_text(), 'custom')

    def test_leaderboard_uses_the_same_sdk_and_respects_game_customizations(self):
        toy_web.stage_dart(self.root)
        for name in ('leaderboard.dart', 'rank_stub.dart', 'rank_web.dart'):
            path = Path('lib/toy') / name
            self.assertEqual((self.root / path).read_bytes(), (toy_web.ROOT / path).read_bytes())
        html = toy_web.prepare_entry('<head></head>')
        self.assertEqual(html.count('toy-sdk.js'), 1)
        self.assertIn('sakuraToyRank', html)
        with self.assertRaisesRegex(ValueError, '重复订阅'):
            toy_web.prepare_entry('<head><script>window.sakuraToyRank = fn</script></head>')
        custom = self.root / 'lib/toy/leaderboard.dart'
        custom.write_text('custom')
        with self.assertRaisesRegex(ValueError, 'leaderboard.dart'):
            toy_web.stage_dart(self.root)
        self.assertEqual(custom.read_text(), 'custom')

    def test_charge_shares_the_sdk_and_rejects_duplicate_bridges(self):
        toy_web.stage_dart(self.root)
        for name in ('charge.dart', 'charge_stub.dart', 'charge_web.dart'):
            path = Path('lib/toy') / name
            self.assertEqual((self.root / path).read_bytes(), (toy_web.ROOT / path).read_bytes())
        html = toy_web.prepare_entry('<head></head>')
        self.assertEqual(html.count('toy-sdk.js'), 1)
        for name in ('sakuraToyCharge', 'sakuraWatchToyCharge'):
            self.assertIn(name, html)
            with self.assertRaisesRegex(ValueError, '重复订阅'):
                toy_web.prepare_entry(f'<head><script>window.{name} = fn</script></head>')
        custom = self.root / 'lib/toy/charge.dart'
        custom.write_text('custom')
        with self.assertRaisesRegex(ValueError, 'charge.dart'):
            toy_web.stage_dart(self.root)
        self.assertEqual(custom.read_text(), 'custom')

    def test_interaction_adapter_is_staged_once_and_preserves_customizations(self):
        toy_web.stage_dart(self.root)
        for name in ('interaction.dart', 'interaction_unlock.dart',
                     'interaction_stub.dart', 'interaction_web.dart'):
            path = Path('lib/toy') / name
            self.assertEqual((self.root / path).read_bytes(), (toy_web.ROOT / path).read_bytes())
        html = toy_web.prepare_entry('<head></head>')
        for token in ('toy-sdk.js', 'sakuraToyInteraction', 'sakuraWatchToyReturn', 'getVideoUserActions'):
            self.assertEqual(html.count(token), 1)
        self.assertIn('getAuthorRelation', html)
        self.assertIn("'navigate'", html)
        for name in ('sakuraToyInteraction', 'sakuraWatchToyReturn'):
            with self.assertRaisesRegex(ValueError, '重复订阅'):
                toy_web.prepare_entry(f'<head><script>window.{name} = fn</script></head>')
        custom = self.root / 'lib/toy/interaction.dart'
        custom.write_text('custom')
        with self.assertRaisesRegex(ValueError, 'interaction.dart'):
            toy_web.stage_dart(self.root)
        self.assertEqual(custom.read_text(), 'custom')

    def test_toy_preserves_viewport_and_detects_missing_foreground(self):
        web = self.root
        html = toy_web.prepare_entry(
            '<head><meta name="viewport" content="width=device-width,initial-scale=1"></head>')
        self.assertEqual(html.count('name="viewport"'), 1)
        self.assertIn('initial-scale=1, viewport-fit=cover', html)
        with self.assertRaisesRegex(ValueError, '重复订阅'):
            toy_web.prepare_entry(html)
        (web / 'index.html').write_text(html)
        (web / 'main.dart.js').write_bytes(b'game')
        with self.assertRaisesRegex(ValueError, 'ToySafeArea'):
            toy_web.finish_toy_web(web)

    def test_text_bridge_is_mandatory_even_without_dart_text_fields(self):
        toy_web.stage_dart(self.root)
        for name in ('text.dart', 'text_web.dart', 'text_stub.dart'):
            path = Path('lib/toy') / name
            self.assertEqual((self.root / path).read_bytes(), (toy_web.ROOT / path).read_bytes())
        with self.assertRaisesRegex(ValueError, '重复订阅'):
            toy_web.prepare_entry('<head><script>window.sakuraToyText = fn</script></head>')
        html = toy_web.prepare_entry('<head></head>')
        self.assertEqual(html.count('toy-sdk.js'), 1)
        self.assertIn('toy.llmChat(', html)
        (self.root / 'main.dart.js').write_bytes(b'window.sakuraWatchToySafeArea')
        index = self.root / 'index.html'
        for token in ('sakuraToyText', 'toy.checkInputSafety('):
            index.write_text(html.replace(token, 'missing'))
            with self.assertRaisesRegex(ValueError, 'checkInputSafety'):
                toy_web.finish_toy_web(self.root)
        index.write_text(html)
        toy_web.finish_toy_web(self.root)

    def test_uv_buffers_and_loaders_are_staged_before_flutter(self):
        app = self.root / 'apps/game'
        package = self.root / 'packages/GameAsset'
        for folder in (app / 'lib', app / 'assets', package / 'assets/3d/textures'):
            folder.mkdir(parents=True)
        (package / 'pubspec.yaml').write_text('name: game_asset\nflutter:\n  assets:\n    - assets/3d/textures/\n')
        (package / 'assets/3d/textures/L01.uv').write_bytes(b'\x00\xff')
        spec = app / 'pubspec.yaml'
        spec.write_text('flutter:\n  assets:\n    - "assets/map.UV" # coordinates\n')
        (app / 'assets/map.UV').write_bytes(b'map')
        loader = app / 'lib/content.dart'
        loader.write_text("load('$id.uv', mesh.uv, 'map.UV', 'normal.uv.png', 'other.uv');")
        index = package / 'assets/index.json'
        index.write_text('["3d/textures/L01.uv"]')
        staged = toy_web.stage_uv_assets(app)
        self.assertEqual(set(staged), {Path('assets/packages/game_asset/assets/3d/textures/L01.bin'),
                                       Path('assets/assets/map.bin')})
        self.assertEqual((package / 'assets/3d/textures/L01.bin').read_bytes(), b'\x00\xff')
        self.assertEqual(loader.read_text(), "load('$id.bin', mesh.uv, 'map.bin', 'normal.uv.png', 'other.uv');")
        self.assertIn('"assets/map.bin" # coordinates', spec.read_text())
        self.assertEqual(json.loads(index.read_text()), ['3d/textures/L01.bin'])
        self.assertEqual(toy_web.stage_uv_assets(app), {})

    def test_uv_collision_preserves_both_files(self):
        assets = self.root / 'game/assets'
        assets.mkdir(parents=True)
        (assets / 'map.uv').write_bytes(b'coordinates')
        (assets / 'map.bin').write_bytes(b'other')
        with self.assertRaisesRegex(ValueError, 'collision'):
            toy_web.stage_uv_assets(assets.parent)
        self.assertEqual((assets / 'map.bin').read_bytes(), b'other')
        self.assertEqual((assets / 'map.uv').read_bytes(), b'coordinates')

    def test_uv_output_checks_bytes_and_both_manifests_without_shaders(self):
        web = self.root / 'web'
        assets = web / 'assets'
        assets.mkdir(parents=True)
        source = self.root / 'map.bin'
        source.write_bytes(b'coordinates')
        output = assets / 'map.bin'
        output.write_bytes(source.read_bytes())
        staged = {output.relative_to(web): source}
        binary, encoded = assets / 'AssetManifest.bin', assets / 'AssetManifest.bin.json'
        binary.write_bytes(b'map.bin')
        encoded.write_text(json.dumps(base64.b64encode(binary.read_bytes()).decode()))
        toy_web.verify_uv_assets(web, staged)
        output.write_bytes(b'damaged')
        with self.assertRaisesRegex(ValueError, 'changed'):
            toy_web.verify_uv_assets(web, staged)
        output.write_bytes(source.read_bytes())
        binary.write_bytes(b'map.uv')
        with self.assertRaisesRegex(ValueError, 'disagree'):
            toy_web.verify_uv_assets(web, staged)
        encoded.write_text(json.dumps(base64.b64encode(binary.read_bytes()).decode()))
        with self.assertRaisesRegex(ValueError, 'Missing'):
            toy_web.verify_uv_assets(web, staged)
        (web / 'unhandled.uv').touch()
        with self.assertRaisesRegex(ValueError, 'unhandled.uv'):
            toy_web.finish_toy_web(web)

    def test_toy_updates_scene_shader_manifests(self):
        web = self.root
        (web / 'index.html').write_text(toy_web.prepare_entry('<head></head>'))
        (web / 'main.dart.js').write_bytes(b'window.sakuraWatchToySafeArea')
        assets = web / 'assets'
        scene = assets / 'flutter_scene_generated'
        scene.mkdir(parents=True)
        (scene / 'a.shaderbundle').write_bytes(b'unchanged')
        (scene / '.gitkeep').touch()
        old, new = b'a.shaderbundle', b'a.compiled.bin'
        (scene / 'manifest.json').write_bytes(old)
        (assets / 'AssetManifest.bin').write_bytes(old)
        encoded = assets / 'AssetManifest.bin.json'
        encoded.write_text(json.dumps(base64.b64encode(old).decode()))
        toy_web.finish_toy_web(web)
        self.assertEqual((scene / 'a.compiled.bin').read_bytes(), b'unchanged')
        self.assertFalse((scene / '.gitkeep').exists())
        self.assertEqual((scene / 'manifest.json').read_bytes(), new)
        self.assertEqual((assets / 'AssetManifest.bin').read_bytes(), new)
        self.assertEqual(base64.b64decode(json.loads(encoded.read_text())), new)
