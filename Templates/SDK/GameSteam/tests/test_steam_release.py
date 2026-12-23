"""Offline packaging checks. Native tools and certificates are simulated."""

import argparse
import json
import os
from pathlib import Path
import plistlib
import shutil
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT / 'Skills/release-game/scripts'))
import release_game as release
import apple_signing

steam = release.load_sdk('GameSteam/steam_release.py')


class Packaging(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.app = self.root / 'project/game'
        (self.app / 'lib').mkdir(parents=True)
        (self.app / 'lib/main.dart').write_text('void main() {}')
        self.manifest = self.app / 'pubspec.yaml'
        self.manifest.write_text('name: game\ndependencies:\n  flutter:\n    sdk: flutter\n')
        plans = self.app.parent / 'plans'
        plans.mkdir()
        (plans / 'manifest.json').write_text(json.dumps({'projectSlug': 'steam-test', 'dimension': '2d'}))
        self.args = argparse.Namespace(workspace=self.root, steam_app_id='480', project_slug=None, output_dir=None)
        self.dll = self.root / 'steam_api64.dll'
        # A fixture for the architecture and symbol checks, never loaded or executed.
        self.dll.write_bytes(b'MZ' + bytes(58) + b'\x40\0\0\0PE\0\0\x64\x86' +
                             b'SteamAPI_SteamUser_v023\0SteamAPI_SteamUtils_v010\0'
                             b'SteamAPI_SteamUserStats_v013\0SteamAPI_RunCallbacks\0')

    def test_id_and_platform(self):
        for value in (None, '', '-1', '0', '0480', '123x', '4294967296'):
            with self.subTest(value=value), self.assertRaisesRegex(ValueError, 'steam-app-id'):
                steam.validate_app_id(value)
        self.assertEqual(steam.validate_app_id('4294967295'), 4294967295)
        with self.assertRaisesRegex(ValueError, 'steam-app-id'):
            release.release(self.args, 'macos')
        for number, platform in [('5', 'toy'), ('6', 'steam-windows'), ('7', 'steam-macos')]:
            with patch('builtins.input', return_value=number), patch('builtins.print'):
                self.assertEqual(release.choose_platform(), platform)
        self.assertTrue(release.load_sdk('bilibiliToy/toy_web.py').BUILD_OPTIONS)

    def test_local_game_dependency_and_macos_entitlements(self):
        self.manifest.write_text(self.manifest.read_text() +
                                 '  game_steam:\n    path: ../../../Templates/SDK/GameSteam\n'
                                 'dev_dependencies:\n  flutter_test:\n    sdk: flutter\n')
        file = self.app / 'macos/Runner/Release.entitlements'
        file.parent.mkdir(parents=True)
        file.write_bytes(plistlib.dumps({steam.SANDBOX: True, 'other': True}))
        options = steam.stage(self.app, 'macos', 480)
        self.assertIn('--dart-define=STEAM_APP_ID=480', options)
        self.assertIn('--target=' + steam.ENTRY, options)
        self.assertEqual(plistlib.loads(file.read_bytes()), dict.fromkeys((*steam.ENTITLEMENTS, 'other'), True))
        self.assertEqual(self.manifest.read_text().count('game_steam:'), 1)
        self.assertNotIn('Templates/', self.manifest.read_text())
        self.assertIn('dev_dependencies:', self.manifest.read_text())
        self.assertTrue((self.app.parent / 'game_steam_sdk/lib/game_steam.dart').is_file())
        self.assertFalse((self.app.parent / 'game_steam_sdk/example').exists())

    def test_conflicting_sources(self):
        (self.app / steam.ENTRY).write_text('custom')
        with self.assertRaisesRegex(ValueError, 'unused'):
            steam.stage(self.app, 'windows', 480)
        (self.app / steam.ENTRY).unlink()
        self.manifest.write_text(self.manifest.read_text() + '  game_steam: ^1.0.0\n')
        with self.assertRaisesRegex(ValueError, 'local path'):
            steam.stage_dependency(self.app)

    def test_mac_signing_and_bundle_checks(self):
        shutil.copytree(ROOT / 'Templates/project/game/macos', self.app / 'macos')
        package = release.package_name('steam-test')
        label = 'Developer ID Application: Example (ABCDEFGHIJ)'
        with patch.object(apple_signing, 'identities', return_value={'fake': (label, 'ABCDEFGHIJ')}):
            apple_signing.configure_apple(self.app, 'macos', package, 'Test', steam=True)
        config = (self.app / 'macos/Runner.xcodeproj/project.pbxproj').read_text()
        for key in ('ENABLE_APP_SANDBOX = "NO"', 'CODE_SIGN_INJECT_BASE_ENTITLEMENTS = "NO"',
                    'ENABLE_HARDENED_RUNTIME = "YES"', label, package):
            self.assertIn(key, config)
        bundle = self.root / 'Test.app'
        frameworks = bundle / 'Contents/Frameworks'
        plugin = frameworks / 'flutter_steamworks.framework/flutter_steamworks'
        plugin.parent.mkdir(parents=True)
        plugin.touch()
        (frameworks / 'libsteam_api.dylib').touch()
        (bundle / 'Contents/Info.plist').write_bytes(plistlib.dumps({'CFBundleIdentifier': package}))
        signature = 'CodeDirectory v=20500 flags=0x10000(runtime)\nAuthority=' + label
        entitlements = dict.fromkeys(steam.ENTITLEMENTS, True)
        with (patch.object(steam.subprocess, 'run') as run,
              patch.object(steam.subprocess, 'check_output') as read):
            run.return_value.stderr = signature
            read.return_value = plistlib.dumps(entitlements)
            steam.verify_macos(bundle, package)
            self.assertIn('--xml', read.call_args.args[0])
            read.return_value = plistlib.dumps({**entitlements, steam.SANDBOX: True})
            with self.assertRaisesRegex(ValueError, 'Sandbox'):
                steam.verify_macos(bundle, package)
            run.return_value.stderr = 'Signature=adhoc'
            with self.assertRaisesRegex(ValueError, 'Developer ID'):
                steam.verify_macos(bundle, package)

    def test_missing_and_incompatible_runtime(self):
        with self.assertRaisesRegex(ValueError, 'STEAM_API_DLL'):
            steam.windows_runtime(None)
        self.dll.write_bytes(self.dll.read_bytes().replace(b'v023', b'v020'))
        with self.assertRaisesRegex(ValueError, 'v023'):
            steam.windows_runtime(self.dll)
        self.dll.write_bytes(b'MZ')
        with self.assertRaisesRegex(ValueError, 'x64'):
            steam.windows_runtime(self.dll)
        with self.assertRaisesRegex(ValueError, 'missing'):
            steam.finish_windows(self.app, self.dll)
        (self.app / 'lib/STEAM_APPID.TXT').touch()
        with self.assertRaisesRegex(ValueError, 'steam_appid'):
            steam.check_files(self.app, [])

    def test_windows_zip_and_isolation(self):
        shutil.copytree(ROOT / 'Templates/project/game/windows', self.app / 'windows')
        original = self.manifest.read_bytes()
        package = release.package_name('steam-test')
        calls = []

        def simulate(cmd, **kwargs):
            calls.append(cmd[1])
            if cmd[1] != 'build':
                return
            app = kwargs['cwd']
            self.assertEqual(cmd[2:4], ['windows', '--release'])
            self.assertIn('--dart-define=GAME_DIMENSION=2d', cmd)
            self.assertIn('--dart-define=STEAM_APP_ID=480', cmd)
            self.assertIn('GameSteam.instance.connect', (app / steam.ENTRY).read_text())
            self.assertIn('/utf-8', (app / 'windows/CMakeLists.txt').read_text())
            self.assertIn(package, (app / 'windows/runner/Runner.rc').read_text())
            folder = app / 'build/windows/x64/runner/Release'
            (folder / 'data').mkdir(parents=True)
            for name in [package + '.exe', 'flutter_steamworks_plugin.dll', 'flutter_windows.dll',
                         'data/app.so', 'data/icudtl.dat']:
                (folder / name).touch()

        with (patch.object(sys, 'platform', 'win32'),
              patch.dict(os.environ, STEAM_API_DLL=str(self.dll)),
              patch.object(release, 'windows_certificate', return_value='test'),
              patch.object(shutil, 'which', return_value='flutter'),
              patch.object(release.subprocess, 'run', side_effect=simulate)):
            release.release(self.args, 'steam-windows')
        self.assertEqual(calls, ['build', 'sign', 'verify'])
        archive = release.one_output(self.root / 'Releases/steam-test/steam-windows-test', '*/*.zip')
        with ZipFile(archive) as zip_file:
            self.assertEqual(zip_file.read('steam_api64.dll'), self.dll.read_bytes())
            self.assertIn(package + '.exe', zip_file.namelist())
            self.assertIn('data/app.so', zip_file.namelist())
        self.assertEqual(self.manifest.read_bytes(), original)
        self.assertFalse((self.app / steam.ENTRY).exists())
        self.assertFalse(any((self.root / 'Tools/Agent').iterdir()))
