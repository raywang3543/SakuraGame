import json
from pathlib import Path
import sys
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'scripts'))
import release_game


class ReleaseTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.workspace = Path(temp.name).resolve()
        self.args = SimpleNamespace(workspace=self.workspace, project_slug=None, output_dir=None)
        project = self.workspace / 'project'
        (project / 'plans').mkdir(parents=True)
        (project / 'plans/manifest.json').write_text(json.dumps({'projectSlug': 'test-game'}))
        (project / 'game/web').mkdir(parents=True)
        (project / 'game/pubspec.yaml').touch()
        (project / 'game/web/index.html').write_text('<head><base href="/"></head>')
        self.enterContext(patch.object(release_game.shutil, 'which', return_value='flutter'))

    def test_native_releases_are_grouped_by_project_and_platform(self):
        self.enterContext(patch.object(release_game, 'android_signing'))
        self.enterContext(patch.object(release_game, 'windows_certificate'))
        package = release_game.package_name('test-game')
        for platform, suffix in [('android', '.apk'), ('ios', '.ipa'), ('macos', '.app'), ('windows', '.zip')]:
            host = 'win32' if platform == 'windows' else 'darwin'
            with self.subTest(platform=platform), patch.object(sys, 'platform', host):
                artifact = self.workspace / ('game' + suffix)
                if suffix == '.app':
                    artifact.mkdir()
                else:
                    artifact.touch()
                with patch.object(release_game, 'build', return_value=artifact):
                    release_game.release(self.args, platform)
                folder, = (self.workspace / 'Releases/test-game' / platform).iterdir()
                self.assertTrue((folder / (package + suffix)).exists())

    def test_toy_keeps_web_and_zip_for_each_build(self):
        source = self.workspace / 'project/game/lib'
        source.mkdir()
        (source / 'main.dart').write_text('// Game-specific HUD')

        def flutter(command, *, cwd, **kwargs):
            self.assertIn('--dart-define=BILIBILI_TOY=true', command)
            for name in ('safe_area.dart', 'watch_stub.dart', 'watch_web.dart'):
                path = Path('lib/toy') / name
                self.assertEqual((cwd / path).read_bytes(), (release_game.TOY_SDK / path).read_bytes())
            self.assertEqual((cwd / 'lib/main.dart').read_text(), '// Game-specific HUD')
            web = cwd / 'build/web'
            (web / 'assets').mkdir(parents=True)
            (web / 'index.html').write_bytes((cwd / 'web/index.html').read_bytes())
            (web / 'main.dart.js').write_bytes(b'window.sakuraWatchToySafeArea')
            (web / 'assets/game.bin').write_bytes(b'game')

        self.args.project_slug = 'other-game'
        self.args.output_dir = self.workspace / 'custom'
        with patch.object(release_game.subprocess, 'run', side_effect=flutter):
            release_game.release(self.args, 'toy')
            release_game.release(self.args, 'toy')
        folders = list((self.args.output_dir / 'other-game/toy').iterdir())
        self.assertEqual(len(folders), 2)
        for folder in folders:
            with ZipFile(folder / (release_game.package_name('other-game') + '.zip')) as archive:
                for name in ('index.html', 'assets/game.bin'):
                    self.assertEqual(archive.read(name), (folder / 'web' / name).read_bytes())
                html = archive.read('index.html')
                self.assertNotIn(b'<base ', html)
                self.assertIn(b'viewport-fit=cover', html)
                self.assertIn(b'toy-sdk.js', html)
                self.assertIn(b'getContainerState()', html)
                self.assertIn(b'onContainerChange(', html)
        self.assertNotIn('toy-sdk', (self.workspace / 'project/game/web/index.html').read_text())
        self.assertFalse((self.workspace / 'project/game/lib/toy').exists())

    def test_missing_sdk_only_blocks_toy(self):
        self.enterContext(patch.object(release_game, 'TOY_SDK', self.workspace / 'missing'))
        self.enterContext(patch.object(release_game, 'configure_android'))
        app = self.workspace / 'project/game'
        apk = app / 'build/app/outputs/flutter-apk/app-release.apk'
        apk.parent.mkdir(parents=True)
        apk.touch()
        with patch.object(release_game.subprocess, 'run') as run:
            self.assertEqual(release_game.build(app, 'android', 'game', {}, None, None), apk)
            self.assertNotIn('--dart-define=BILIBILI_TOY=true', run.call_args.args[0])
            with self.assertRaisesRegex(ValueError, 'toy_web.py'):
                release_game.release(self.args, 'toy')
            run.assert_called_once()
        self.assertFalse((self.workspace / 'Releases').exists())

    def test_common_template_has_no_toy_dependency(self):
        app = Path(__file__).resolve().parents[3] / 'Templates/project/game'
        self.assertFalse((app / 'lib/toy').exists())
        self.assertNotIn('ToySafeArea', (app / 'lib/main.dart').read_text())
        self.assertNotIn('toy-sdk.js', (app / 'web/index.html').read_text())

    def test_incomplete_toy_output_is_not_delivered(self):
        archive = self.workspace / 'game.zip'
        archive.touch()
        with patch.object(release_game, 'build', return_value=archive), self.assertRaises(OSError):
            release_game.release(self.args, 'toy')
        self.assertEqual(list((self.workspace / 'Releases/test-game/toy').glob('*')), [])
