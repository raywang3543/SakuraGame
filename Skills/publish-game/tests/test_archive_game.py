import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
from uuid import uuid4

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'scripts'))
import archive_game


class ArchiveTest(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.workspace = Path(temporary.name)
        self.project = self.workspace / 'project'
        self.destination = self.workspace / 'Templates/product/sample'
        self.game_id = str(uuid4())
        self.record = json.dumps({'name': 'sample', 'gameId': self.game_id, 'mainBgm': 'music/theme.mp3'})
        for name in ('apps/sample/index.html', 'icons/sample/icon.png', 'icons/sample/icon.webp'):
            path = self.workspace / 'GameService' / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.touch()
        self.keep = [
            'pubspec.yaml', 'pubspec.lock', 'plans/manifest.json', 'game/pubspec.yaml',
            'game/lib/main.dart', 'game/assets/test/image.png', 'game/lib/build/data.dart',
            'packages/net/flutter_adapter/pubspec.yaml', 'packages/net/flutter_adapter/lib/net.dart',
        ]
        self.remove = [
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
        with patch.object(archive_game, 'write_atomic', side_effect=OSError('index failure')):
            with self.assertRaisesRegex(OSError, 'index failure'):
                archive_game.archive(self.workspace, 'sample', self.game_id)
        self.assertFalse(self.destination.exists())
        for name in self.keep + self.remove:
            self.assertEqual((self.project / name).read_text(), name)
        self.assertEqual((self.project / archive_game.MARKER).read_text(), self.record)
