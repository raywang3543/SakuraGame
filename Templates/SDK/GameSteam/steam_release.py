"""Steam-specific staging and artifact checks for release-game."""

from pathlib import Path
import plistlib
import re
import shutil
import subprocess

ROOT = Path(__file__).resolve().parent
ENTRY = 'lib/game_steam_main.dart'
ENTITLEMENTS = ('com.apple.security.cs.disable-library-validation',
                'com.apple.security.cs.allow-dyld-environment-variables')
SANDBOX = 'com.apple.security.app-sandbox'


def validate_app_id(value):
    if not re.fullmatch(r'[1-9][0-9]{0,9}', value or '') or int(value) > 0xffffffff:
        raise ValueError('Specify --steam-app-id with a decimal AppID from 1 to 4294967295.')
    return int(value)


def windows_runtime(path):
    if not path:
        raise ValueError('Set STEAM_API_DLL to the Steamworks SDK redistributable_bin/win64/steam_api64.dll.')
    dll = Path(path).expanduser().resolve()
    if dll.name.lower() != 'steam_api64.dll' or not dll.is_file():
        raise ValueError(f'Expected the official win64 steam_api64.dll at {dll}.')
    data = dll.read_bytes()
    header = int.from_bytes(data[60:64], 'little')
    if data[:2] != b'MZ' or data[header:header+6] != b'PE\0\0\x64\x86':
        raise ValueError(f'Expected a Windows x64 Steam runtime: {dll}')
    for symbol in (b'SteamAPI_SteamUser_v023', b'SteamAPI_SteamUtils_v010',
                   b'SteamAPI_SteamUserStats_v013', b'SteamAPI_RunCallbacks'):
        if symbol + b'\0' not in data:
            raise ValueError(f'{dll} lacks {symbol.decode()}. Check the Steamworks SDK version.')
    return dll


def stage_dependency(app):
    # Only the library is needed. Keep it separate from the game's own packages.
    manifest = app / 'pubspec.yaml'
    text = manifest.read_text(encoding='utf-8')
    deps = re.search(r'^dependencies:[ \t]*(?:#.*)?\n((?:[ \t].*\n|#.*\n|\n)*)', text + '\n', re.M)
    if not deps:
        raise ValueError('Use a block dependencies section in the game pubspec.yaml.')
    body = deps[1]
    indent = re.search(r'^( +)\w', body, re.M)
    pad = indent[1] if indent else '  '
    # Replace only an existing local path entry, never silently discard a custom dependency.
    local = re.compile(rf'^{pad}game_steam:[ \t]*(?:#.*)?\n{pad} +path: .+\n', re.M)
    matches = re.findall(r'^ +game_steam:', text, re.M)
    if matches:
        if len(matches) != 1 or not local.search(body):
            raise ValueError('Use a block game_steam local path dependency or remove it in the release copy.')
        body = local.sub('', body, count=1)
    sdk = app.parent / 'game_steam_sdk'
    sdk.mkdir()
    shutil.copy2(ROOT / 'pubspec.yaml', sdk)
    shutil.copytree(ROOT / 'lib', sdk / 'lib')
    entry = f'{pad}game_steam:\n{pad}  path: ../game_steam_sdk\n'
    manifest.write_text(text[:deps.start(1)] + entry + body + text[deps.end(1):], encoding='utf-8')


def stage(app, platform, app_id):
    if not (app / 'lib/main.dart').is_file() or (app / ENTRY).exists():
        raise ValueError(f'Expected lib/main.dart and an unused {ENTRY} in the game.')
    stage_dependency(app)
    shutil.copyfile(ROOT / 'tool/steam_main.dart.in', app / ENTRY)
    options = [f'--target={ENTRY}', f'--dart-define=STEAM_APP_ID={app_id}']
    if platform == 'windows':
        with (app / 'windows/CMakeLists.txt').open('a', encoding='utf-8') as file:
            file.write('\nif(MSVC)\n  target_compile_options(flutter_steamworks_plugin PRIVATE /utf-8)\nendif()\n')
    elif platform == 'macos':
        file = app / 'macos/Runner/Release.entitlements'
        values = plistlib.loads(file.read_bytes()) if file.is_file() else {}
        values.pop(SANDBOX, None)
        values.update(dict.fromkeys(ENTITLEMENTS, True))
        file.write_bytes(plistlib.dumps(values))
    else:
        raise ValueError(f'Unsupported Steam platform: {platform}')
    return options


def check_files(folder, required):
    for name in required:
        if not (folder / name).is_file():
            raise ValueError(f'Steam build missing {folder / name}')
    if any(p.name.lower() == 'steam_appid.txt' for p in folder.rglob('*')):
        raise ValueError('Remove steam_appid.txt from the build. It overrides Steam launch settings.')


def finish_windows(folder, dll):
    check_files(folder, ['flutter_steamworks_plugin.dll', 'flutter_windows.dll',
                         'data/app.so', 'data/icudtl.dat'])
    shutil.copy2(dll, folder / 'steam_api64.dll')


def verify_macos(bundle, package):
    check_files(bundle, ['Contents/Frameworks/libsteam_api.dylib',
                         'Contents/Frameworks/flutter_steamworks.framework/flutter_steamworks'])
    info = plistlib.loads((bundle / 'Contents/Info.plist').read_bytes())
    if info.get('CFBundleIdentifier') != package:
        raise ValueError('Unexpected Steam bundle identifier.')
    subprocess.run(['codesign', '--verify', '--strict', '--deep', bundle], check=True)
    details = subprocess.run(['codesign', '-dv', '--verbose=4', bundle],
                             check=True, capture_output=True, text=True).stderr
    if ('Authority=Developer ID Application:' not in details or
            not re.search(r'^CodeDirectory .*flags=.*\([^)]*\bruntime\b', details, re.M)):
        raise ValueError('Steam requires a Developer ID Application signature with hardened runtime.')
    data = subprocess.check_output(['codesign', '-d', '--entitlements', '-', '--xml', bundle])
    values = plistlib.loads(data)
    if values.get('com.apple.security.get-task-allow'):
        raise ValueError('Remove the debug entitlement get-task-allow before distributing a Steam build.')
    if values.get(SANDBOX) or not all(values.get(key) for key in ENTITLEMENTS):
        raise ValueError('Check the signed Steam entitlements and disable App Sandbox in the release copy.')
