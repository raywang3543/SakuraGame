import json
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'scripts'))
from prepare_release import read_plan_metadata
from publish_game import WEB_AUDIO_ROOT, validate_main_bgm


class MainBgmTest(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)

    def metadata(self, **fields):
        path = self.root / 'manifest.json'
        path.write_text(json.dumps(dict(title='Game', originalDescription='Story', dimension='3d', **fields)))
        return read_plan_metadata(path)

    def test_optional_music(self):
        self.assertNotIn('mainBgm', self.metadata())
        for name in ['music/主题 1.mp3', 'orchard.mp3', 'song.wav', 'loop.ogg']:
            self.assertEqual(self.metadata(mainBgm=name)['mainBgm'], name)

    def test_invalid_music(self):
        for name in [None, 3, '', '/root.mp3', '../other.mp3', 'audio//a.mp3', 'music/../a.mp3',
                     'https://example.org/a.mp3', 'song.mp3?x', 'a.js', r'music\a.mp3']:
            with self.subTest(name=name), self.assertRaisesRegex(ValueError, 'mainBgm'):
                self.metadata(mainBgm=name)

    def test_built_file(self):
        name = 'music/loop.mp3'
        track = self.root / WEB_AUDIO_ROOT / name
        with self.assertRaises(ValueError):
            validate_main_bgm(name, self.root)
        track.parent.mkdir(parents=True)
        track.touch()
        with self.assertRaises(ValueError):
            validate_main_bgm(name, self.root)
        track.write_bytes(b'music')
        validate_main_bgm(name, self.root)
        (track.parent.parent / 'alias').symlink_to(track.parent, target_is_directory=True)
        with self.assertRaises(ValueError):
            validate_main_bgm('alias/loop.mp3', self.root)
