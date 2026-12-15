import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
from uuid import uuid4

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'scripts'))
import archive_game
from install_icon import install_icon


class ArchiveTest(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.workspace = Path(temporary.name)
        self.project = self.workspace / 'project'
        self.destination = self.workspace / 'Templates/product/sample'
        self.game_id = str(uuid4())
        self.record = json.dumps({'name': 'sample', 'gameId': self.game_id, 'mainBgm': 'music/theme.mp3'})
        self.web = self.workspace / 'GameService/apps/sample'
        self.write(self.web / 'index.html', b'game')
        self.staged = self.workspace / 'staged'
        self.write(self.staged / 'icon.png', b'png')
        self.write(self.staged / 'icon.webp', b'webp')
        self.keep = [
            'pubspec.yaml', 'pubspec.lock', 'plans/manifest.json', 'game/pubspec.yaml',
            'game/lib/main.dart', 'game/assets/test/image.png', 'game/lib/build/data.dart',
            'game/assets/review/icon.png', 'game/shaders/example.frag',
            'packages/net/flutter_adapter/pubspec.yaml', 'packages/net/flutter_adapter/lib/net.dart',
        ]
        self.remove = [
            'review/report.md', 'review/evidence/recording.wav',
            '.dart_tool/package_config.json', 'game/build/web/main.dart.js',
            'game/test/unit.dart', 'game/integration_test/smoke.dart', 'game/test_driver/main.dart',
            'game/coverage/lcov.info', 'game/macos/Pods/file', 'game/.flutter-plugins-dependencies',
            'packages/net/flutter_adapter/test/net_test.dart',
        ]
        for name in self.keep + self.remove:
            path = self.project / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(name)
        (self.project / archive_game.MARKER).write_text(self.record)
        install_icon(self.workspace, 'sample', self.staged)

    def write(self, path, data):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)

    def test_game_icons_survive_archive_alongside_flutter_icons(self):
        icons = self.web / 'icons'
        icons.rename(self.workspace / 'previous')
        self.write(icons / 'Icon-512.png', b'flutter')
        self.assertEqual(install_icon(self.workspace, 'sample', self.staged), icons)
        archive_game.archive(self.workspace, 'sample', self.game_id)
        self.assertEqual((icons / 'Icon-512.png').read_bytes(), b'flutter')
        self.assertEqual((icons / 'icon.png').read_bytes(), b'png')
        self.assertEqual((icons / 'icon.webp').read_bytes(), b'webp')
        self.assertFalse((self.workspace / 'GameService/icons').exists())

    def test_partial_install_cannot_overwrite_existing_files_or_pass_archive(self):
        icons = self.web / 'icons'
        (icons / 'icon.png').unlink()
        self.write(self.staged / 'icon.webp', b'changed')
        with self.assertRaisesRegex(ValueError, '占用'):
            install_icon(self.workspace, 'sample', self.staged)
        self.assertFalse((icons / 'icon.png').exists())
        self.assertEqual((icons / 'icon.webp').read_bytes(), b'webp')
        with self.assertRaisesRegex(ValueError, 'icon.png'):
            archive_game.archive(self.workspace, 'sample', self.game_id)
        self.assertTrue(self.project.exists())

    def test_linked_icon_directory_is_refused(self):
        icons = self.web / 'icons'
        outside = self.workspace / 'outside'
        icons.rename(outside)
        icons.symlink_to(outside, target_is_directory=True)
        with self.assertRaisesRegex(ValueError, '图标目录'):
            install_icon(self.workspace, 'sample', self.staged)
        with self.assertRaisesRegex(ValueError, '图标目录'):
            archive_game.archive(self.workspace, 'sample', self.game_id)

    def test_only_final_exports_are_archived(self):
        bundle = self.workspace / 'GameService/apps/sample/assets/packages/game_asset/assets'
        assets = self.project / 'packages/GameAsset/assets'
        for source, key in (
            ('audios/music/theme.mp3', 'shared/audio/music/theme.mp3'),
            ('audios/sfx/hit.wav', 'shared/audio/sfx/hit.wav'),
            ('arts/models/scenes/a.lighting.json', '3d/models/scenes/a.lighting.json'),
            ('arts/3d/models/a.glb', '3d/models/a.glb'),
            ('arts/icon.png', 'shared/images/icon.png'),
            ('arts/fonts/OFL.txt', 'shared/fonts/OFL.txt'),
            ('arts/2d/shaders/paper.frag', '2d/shaders/paper.frag'),
        ):
            content = key.encode()
            self.write(self.project / source, content)
            self.write(assets / key, content)
            self.write(bundle / key, b'compiled' if key.endswith('.frag') else content)

        extra = ['audios/stems/hit.wav', 'audios/music/old.mp3', 'audios/mix.py',
                 'arts/prints/icon.png', 'arts/source/hero.svg', 'arts/models/build.py',
                 'arts/3d/models/a.lighting.json', 'arts/images/icon.png']
        for name in extra:
            self.write(self.project / name, b'preview')
        self.write(assets / 'shared/audio/music/old.mp3', b'preview')
        self.write(self.workspace / 'Tools/Agent/another-task/notes', b'keep')
        archive_game.archive(self.workspace, 'sample', self.game_id)
        temp, = (self.workspace / 'Tools/Agent').glob('sample-exports-*')
        self.assertEqual((self.workspace / 'Tools/Agent/another-task/notes').read_bytes(), b'keep')
        for name in extra:
            self.assertFalse((self.destination / name).exists(), name)
            self.assertEqual((temp / name).read_bytes(), b'preview')
        self.assertFalse((self.destination / 'arts/prints').exists())
        self.assertTrue((self.destination / 'arts/icon.png').is_file())
        self.assertEqual((self.destination / 'arts/2d/shaders/paper.frag').read_bytes(),
                         b'2d/shaders/paper.frag')
        self.assertEqual(sum(p.is_file() for root in ['arts', 'audios']
                             for p in (self.destination / root).rglob('*')), 7)

    def test_links_and_unmatched_exports_without_bundle(self):
        outside = self.workspace / 'outside'
        self.write(outside / 'keep', b'untouched')
        for name in ['arts', 'review']:
            if name == 'review':
                (self.project / name).rename(self.project / 'old-results')
            (self.project / name).symlink_to(outside, target_is_directory=True)
        self.write(self.project / 'audios/unconfirmed.wav', b'unknown')
        archive_game.archive(self.workspace, 'sample', self.game_id)
        self.assertEqual((outside / 'keep').read_bytes(), b'untouched')
        for name in ['arts', 'audios', 'review']:
            self.assertFalse((self.destination / name).is_symlink())
            self.assertFalse((self.destination / name).exists())
        temp, = (self.workspace / 'Tools/Agent').glob('sample-exports-*')
        self.assertTrue((temp / 'arts').is_symlink())
        self.assertEqual((temp / 'audios/unconfirmed.wav').read_bytes(), b'unknown')

    def test_clean_archive(self):
        (self.project / 'game/external').symlink_to(self.workspace, target_is_directory=True)
        (self.workspace / '.DS_Store').touch()
        archive_game.archive(self.workspace, 'sample', self.game_id)
        self.assertTrue((self.workspace / '.DS_Store').exists())
        self.assertFalse(self.project.exists())
        for name in self.keep:
            self.assertEqual((self.destination / name).read_text(), name)
        for name in self.remove:
            self.assertFalse((self.destination / name).exists(), name)
        marker = self.workspace / 'GameService/apps/sample' / archive_game.MARKER
        self.assertTrue(json.loads(marker.read_text())['publishedAt'])
        self.assertEqual(json.loads(marker.read_text())['mainBgm'], 'music/theme.mp3')
        self.assertEqual(json.loads((self.destination.parent / 'index.json').read_text()),
                         {self.game_id: 'sample'})

    def test_index_failure_restores_excluded_files(self):
        self.write(self.project / 'audios/stems/take.wav', b'backup')
        with patch.object(archive_game, 'write_atomic', side_effect=OSError('index failure')):
            with self.assertRaisesRegex(OSError, 'index failure'):
                archive_game.archive(self.workspace, 'sample', self.game_id)
        self.assertFalse(self.destination.exists())
        self.assertEqual((self.project / 'audios/stems/take.wav').read_bytes(), b'backup')
        self.assertFalse(list((self.workspace / 'Tools/Agent').glob('sample-exports-*')))
        for name in self.keep + self.remove:
            self.assertEqual((self.project / name).read_text(), name)
        self.assertEqual((self.project / archive_game.MARKER).read_text(), self.record)
