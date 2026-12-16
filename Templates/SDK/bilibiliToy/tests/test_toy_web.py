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
