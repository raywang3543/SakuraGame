"""Exercise sprite stack installation without modifying the game workspace."""
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / 'scripts/sync_sprite_stack.py'


class SpriteStackSyncTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        root = Path(temp.name)
        self.source = root / 'output/rover'
        self.source.mkdir(parents=True)
        self.project = root / 'selected project'
        package = self.project / 'packages/GameAsset'
        package.mkdir(parents=True)
        (package / 'pubspec.yaml').write_text('name: game_asset\n')
        self.arts = self.project / 'arts/2d/atlases/rover'
        self.assets = package / 'assets/2d/atlases/rover'
        for name in ('stack.png', 'normal.png', 'shadow.png', 'source.png', 'heightmap.png',
                     'bottom.png', 'config.json', 'preview.webp'):
            (self.source / name).write_bytes(name.encode())
        self.manifest()

    def manifest(self, **fields):
        data = {'version': 1, 'texture': 'stack.png', **fields}
        (self.source / 'stack.json').write_text(json.dumps(data))

    def sync(self, success=True):
        result = subprocess.run([sys.executable, '-B', str(SCRIPT), str(self.source),
                                 '--project', str(self.project)], capture_output=True, text=True)
        self.assertEqual(result.returncode == 0, success, result.stderr)

    def snapshot(self, dest):
        return {p.name: p.read_bytes() for p in dest.iterdir()}

    def test_only_referenced_files_and_prune_retired_maps(self):
        for fields in ({'normal': 'normal.png', 'shadow': 'shadow.png'},
                       {'shadow': 'shadow.png'}, {}, {'normal': 'normal.png'}):
            with self.subTest(fields=fields):
                self.manifest(**fields)
                self.sync()
                expected = {name: (self.source / name).read_bytes()
                            for name in ('stack.json', 'stack.png', *fields.values())}
                for dest in (self.arts, self.assets):
                    self.assertEqual(self.snapshot(dest), expected)

    def test_missing_or_unsafe_reference_leaves_installed_files_intact(self):
        self.sync()
        before = self.snapshot(self.arts)
        (self.source / 'normal.png').unlink()
        for fields in ({'normal': 'normal.png'}, {'texture': '../stack.png'}, {'shadow': 'source.png'}):
            self.manifest(**fields)
            self.sync(success=False)
            for dest in (self.arts, self.assets):
                self.assertEqual(self.snapshot(dest), before)

    def test_preserves_unrelated_files_and_refuses_conflicts_in_either_copy(self):
        self.sync()
        license_file = self.assets / 'LICENSE'
        license_file.write_text('keep')
        self.sync()
        self.assertEqual(license_file.read_text(), 'keep')
        before = self.snapshot(self.arts)
        self.manifest(shadow='shadow.png')
        conflict = self.assets / 'shadow.png'
        conflict.write_text('unrelated')
        self.sync(success=False)
        self.assertEqual(conflict.read_text(), 'unrelated')
        self.assertEqual(self.snapshot(self.arts), before)

    def test_does_not_write_through_a_linked_destination(self):
        self.assets.parent.mkdir(parents=True)
        self.assets.symlink_to(self.source, target_is_directory=True)
        before = self.snapshot(self.source)
        self.sync(success=False)
        self.assertEqual(self.snapshot(self.source), before)
        self.assertFalse((self.arts / 'stack.json').exists())


if __name__ == '__main__':
    unittest.main()
