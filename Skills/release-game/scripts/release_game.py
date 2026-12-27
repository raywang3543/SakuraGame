#!/usr/bin/env python3
"""Package the current SakuraGame project as a local release for one platform."""

import argparse
from datetime import datetime
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory
from urllib.parse import urlsplit
from xml.dom import minidom
from xml.parsers.expat import ExpatError
from xml.sax.saxutils import escape

from apple_signing import configure_apple

# Reuse the publication lock, project lookup, archive exclusions and web metadata handling.
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'publish-game/scripts'))
from archive_game import PACKAGE_EXCLUDES, PLATFORM_EXCLUDES
from publish_game import find_project, publication_lock, read_metadata
from web_metadata import set_web_metadata


PLATFORMS = {
    'android': 'Android', 'ios': 'iOS', 'macos': 'macOS',
    'windows': 'Windows', 'toy': 'Bilibili Toy',
    'steam-windows': 'Steam Windows', 'steam-macos': 'Steam macOS',
}

ANDROID_KEYSTORE = 'sakuraGame-release.jks'
ANDROID_ALIAS = 'SakuraGame'
ANDROID_PASSWORD = 'wl316214'
ANDROID_PROPERTIES = (
    f'storePassword={ANDROID_PASSWORD}\n'
    f'keyPassword={ANDROID_PASSWORD}\n'
    f'keyAlias={ANDROID_ALIAS}\n'
    f'storeFile={ANDROID_KEYSTORE}\n'
)


def load_sdk(project_root, relative):
    entry = project_root / 'Templates/SDK' / relative
    if not entry.resolve().is_relative_to(project_root):
        raise ValueError(f'Platform build script outside the project root: {entry}')
    if not entry.is_file():
        raise ValueError(f'Platform build script missing: {entry}')
    spec = importlib.util.spec_from_file_location(entry.stem, entry)
    sdk = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(sdk)
    return sdk


def choose_platform():
    print('Choose a release platform:')
    for number, label in enumerate(PLATFORMS.values(), 1):
        print(f'{number}. {label}')
    choice = input('Enter a number or platform name: ').strip().lower()
    if choice == '安卓':
        return 'android'
    for number, (key, label) in enumerate(PLATFORMS.items(), 1):
        if choice in (str(number), key, label.lower()):
            return key
    raise ValueError('No valid platform selected.')


def network_options(args):
    mode = args.network
    if mode is None:
        mode = input('Enable network multiplayer? (on/off, off requires a prepared offline copy): ').strip().lower()
    if mode == 'off':
        if args.gamenet_signal is not None or args.gamenet_stun is not None:
            raise ValueError('Omit GameNet addresses with --network off.')
        return []
    if mode != 'on':
        raise ValueError('Select --network on or --network off.')

    signal = args.gamenet_signal
    if signal is None:
        signal = input('Public GameNet signaling base URL (https://host/): ')
    signal = signal.strip()
    url = urlsplit(signal)
    if (url.scheme != 'https' or not url.hostname or url.username is not None
            or url.netloc.endswith(':') or url.port == 0 or re.search(r'[\s\\?#]', signal)):
        raise ValueError('Use a public HTTPS signaling URL without credentials, query or fragment.')

    stun = args.gamenet_stun
    if stun is None:
        stun = input('Public STUN URI (stun:host[:port]): ')
    stun = stun.strip()
    if not re.fullmatch(r'stun:(?:[a-zA-Z0-9._-]+|\[[0-9a-fA-F:]+\])(?::[0-9]{1,5})?', stun):
        raise ValueError('Use a single STUN URI in the form stun:host[:port].')
    server = urlsplit('//' + stun.removeprefix('stun:'))
    if server.port == 0:
        raise ValueError('STUN port must be between 1 and 65535.')
    return [f'--dart-define=GAMENET_SIGNAL={signal}', f'--dart-define=GAMENET_STUN={stun}']


def add_android_network_permissions(manifest, content):
    android = 'http://schemas.android.com/apk/res/android'
    try:
        document = minidom.parseString(content)
    except ExpatError as error:
        raise ValueError(f'Invalid {manifest}: {error}') from error
    root = document.documentElement
    application = next((node for node in root.childNodes if node.nodeName == 'application'), None)
    if root.tagName != 'manifest' or application is None:
        raise ValueError(f'Missing manifest or application in {manifest}.')
    declared = {node.getAttributeNS(android, 'name'): node for node in root.childNodes
                if node.nodeName == 'uses-permission'}
    for name in ('android.permission.INTERNET', 'android.permission.ACCESS_NETWORK_STATE'):
        if name in declared:
            node = declared[name]
            if (node.hasAttributeNS(android, 'maxSdkVersion')
                    or node.getAttributeNS('http://schemas.android.com/tools', 'node') == 'remove'):
                raise ValueError(f'Conflicting permission restriction for {name} in {manifest}.')
            continue
        node = document.createElement('uses-permission')
        node.setAttributeNS(android, 'android:name', name)
        root.insertBefore(node, application)
        root.insertBefore(document.createTextNode('\n    '), application)
    return document.toxml(encoding='utf-8')


def package_name(slug):
    if not isinstance(slug, str) or not re.fullmatch(r'[a-z0-9-]+', slug) or not slug.strip('-'):
        raise ValueError('Set projectSlug in project/plans/manifest.json or use '
                         '--project-slug to specify a unique ID (lowercase letters, digits and hyphens).')
    # A fixed letter starts the ID. Hash the original slug to distinguish a-b from ab.
    stem = slug.replace('-', '')[:28]
    digest = hashlib.sha256(slug.encode()).hexdigest()[:12]
    return f'com.sakuragame.g{stem}{digest}'


def copy_project(project, source, destination):
    def ignore(directory, names):
        folder = Path(directory)
        excluded = {'.DS_Store', '.git', '__pycache__', 'key.properties'}
        if folder == project or 'pubspec.yaml' in names:
            excluded.update(PACKAGE_EXCLUDES)
        for name in names:
            path = folder / name
            if path.is_relative_to(source) and path.relative_to(source).as_posix() in PLATFORM_EXCLUDES:
                excluded.add(name)
            if name.endswith(('.jks', '.keystore', '.p12', '.pfx', '.mobileprovision')):
                excluded.add(name)
        return excluded

    # Preserve the Dart workspace and ../packages dependencies. Dereference links to protect the original.
    shutil.copytree(project, destination, ignore=ignore)
    return destination / source.relative_to(project)


def updated_settings(path, replacements):
    """Apply all substitutions in memory and validate each template match before writing."""
    content = path.read_text(encoding='utf-8')
    for pattern, value in replacements:
        content, count = re.subn(pattern, lambda _: value, content, flags=re.MULTILINE)
        if count != 1:
            raise ValueError(f'Expected one matching template setting. Check {path.name} for {pattern}')
    return content


def configured_keystore(properties):
    # Match Gradle Properties.load(InputStream) and resolve paths relative to the configuration file.
    text = properties.read_text(encoding='latin-1')
    matches = re.findall(r'^[ \t]*storeFile(?:[ \t]*[=:][ \t]*|[ \t]+)(.*)$', text, re.MULTILINE)
    if not matches or not matches[-1].strip():
        raise ValueError(f'Missing storeFile in {properties}. Complete the original signing configuration.')
    value = re.sub(r'\\u([0-9a-fA-F]{4})|\\(.)',
                   lambda m: chr(int(m[1], 16)) if m[1] else m[2], matches[-1])
    return properties.parent / value


def generate_android_signing(properties, package):
    directory = properties.parent
    keystore = directory / ANDROID_KEYSTORE
    directory.mkdir(mode=0o700, parents=True, exist_ok=True)
    # Stage complete files on the same volume and hard-link exclusively to prevent overwriting credentials.
    with TemporaryDirectory(prefix='.sign-', dir=directory) as temp:
        key = Path(temp) / ANDROID_KEYSTORE
        config = Path(temp) / 'key.properties'
        if not keystore.is_file():
            keytool = shutil.which('keytool')
            if not keytool and os.getenv('JAVA_HOME'):
                binary = 'keytool.exe' if os.name == 'nt' else 'keytool'
                keytool = shutil.which(str(Path(os.environ['JAVA_HOME']) / 'bin' / binary))
            if not keytool:
                raise ValueError('Android signing requires JDK keytool. Set JAVA_HOME or add it to PATH.')
            subprocess.run([
                keytool, '-genkeypair', '-noprompt', '-storetype', 'JKS',
                '-keystore', str(key), '-alias', ANDROID_ALIAS,
                '-keyalg', 'RSA', '-keysize', '3072', '-validity', '10000',
                '-dname', f'CN={package}, O=SakuraGame',
                '-storepass:env', 'SAKURA_KEY_PASSWORD', '-keypass:env', 'SAKURA_KEY_PASSWORD',
            ], env={**os.environ, 'SAKURA_KEY_PASSWORD': ANDROID_PASSWORD}, check=True)
            key.chmod(0o600)
        if not properties.is_file():
            config.write_text(ANDROID_PROPERTIES, encoding='ascii', newline='\n')
            config.chmod(0o600)
        if key.is_file():
            os.link(key, keystore)
        if config.is_file():
            os.link(config, properties)
    print(f'Android signing files saved. Back up {keystore} and {properties}.', flush=True)


def android_signing(source, package, args):
    requested = (args.android_key_properties or source / 'android/key.properties').expanduser().resolve()
    # New games and remakes replace project/. Keep generated keys outside the workspace by stable package ID.
    managed = Path.home() / '.sakuragame' / 'android' / package / 'key.properties'
    missing = requested
    if requested.is_file():
        missing = configured_keystore(requested)
        if missing.is_file():
            return requested

    properties = managed
    if not requested.exists() and (requested.parent / ANDROID_KEYSTORE).is_file():
        # If the keystore exists, supply only the configuration. Never regenerate the key.
        properties = requested
    keystore = properties.parent / ANDROID_KEYSTORE
    if properties.is_file():
        if properties.read_text(encoding='latin-1') != ANDROID_PROPERTIES:
            raise ValueError(f'Unexpected signing configuration. Check the original file {properties}.')
        if keystore.is_file():
            if args.android_key_properties and requested != managed:
                raise ValueError(f'Signing material missing: {missing}. To reuse {managed}, omit '
                                 '--android-key-properties.')
            print(f'Reusing Android signing configuration: {managed}', flush=True)
            return managed
        missing = keystore

    if keystore.is_file():
        question = f'{keystore} already exists. Generate only {properties} for it?'
    else:
        question = (f'Generate a new Android keystore {keystore} and key.properties for {package}? '
                    'A new key cannot replace the original signing key for updates to a published game.')
    print(f'Missing Android signing material: {missing}', flush=True)
    if not args.generate_android_signing:
        try:
            answer = input(f'{question} [y/N] ').strip().casefold()
        except EOFError:
            raise ValueError(f'{question} Ask the user first. Retry with --generate-android-signing only after explicit confirmation.') from None
        if answer not in ('y', 'yes', '是', '确认', '同意'):
            raise ValueError('Generation was not confirmed. Packaging canceled. Specify the original configuration with --android-key-properties.')
    generate_android_signing(properties, package)
    return properties


def configure_android(app, package, title, *, network):
    gradle = app / 'android/app/build.gradle.kts'
    signing = '''    signingConfigs {
        create("sakuraRelease") {
            val config = file(requireNotNull(System.getenv("SAKURA_ANDROID_PROPERTIES")))
            val props = Properties()
            config.inputStream().use { props.load(it) }
            fun field(name: String) = props.getProperty(name)?.takeIf { it.isNotBlank() }
                ?: error("Android release signing is missing $name. Complete key.properties")
            val keyFile = config.parentFile.resolve(field("storeFile"))
            require(keyFile.isFile) { "Android release keystore missing. Check storeFile: $keyFile" }
            keyAlias = field("keyAlias")
            require(!keyAlias.equals("androiddebugkey", true)) { "Provide a release signing key. Debug keys are not allowed" }
            keyPassword = field("keyPassword")
            storeFile = keyFile
            storePassword = field("storePassword")
        }
    }

    buildTypes {'''
    # Preserve namespace and MainActivity package. Only applicationId determines the installation ID.
    text = updated_settings(gradle, [
        (r'applicationId\s*=\s*"[^"]+"', f'applicationId = "{package}"'),
        (r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)',
         'signingConfig = signingConfigs.getByName("sakuraRelease")'),
        (r'^    buildTypes\s*\{', signing),
    ])
    if 'import java.util.Properties' not in text:
        text = 'import java.util.Properties\n\n' + text
    manifest = app / 'android/app/src/main/AndroidManifest.xml'
    label = escape(title, {'"': '&quot;'})
    xml = updated_settings(manifest, [(r'android:label="[^"]*"', f'android:label="{label}"')]).encode('utf-8')
    if network:
        xml = add_android_network_permissions(manifest, xml)
    gradle.write_text(text, encoding='utf-8')
    manifest.write_bytes(xml)


def configure_windows(app, package, steam):
    cmake = app / 'windows/CMakeLists.txt'
    text = updated_settings(cmake, [(r'set\(BINARY_NAME\s+"[^"]+"\)', f'set(BINARY_NAME "{package}")')])
    if steam:
        text += steam.WINDOWS_CMAKE
    resource = app / 'windows/runner/Runner.rc'
    fields = {'InternalName': package, 'ProductName': package,
              'OriginalFilename': package + '.exe', 'CompanyName': 'SakuraGame'}
    values = updated_settings(resource, [
        (rf'VALUE "{field}", "[^"]*"', f'VALUE "{field}", "{value}"') for field, value in fields.items()
    ])
    cmake.write_text(text, encoding='utf-8')
    resource.write_text(values, encoding='utf-8')


def windows_certificate():
    thumbprint = os.environ.get('SAKURA_WINDOWS_CERT_SHA1', '').replace(' ', '')
    if not re.fullmatch(r'[0-9a-fA-F]{40}', thumbprint):
        raise ValueError('Import a code-signing certificate and private key (e.g. .pfx) into the current user personal certificate store. '
                         'Set SAKURA_WINDOWS_CERT_SHA1 to the certificate fingerprint.')
    if not shutil.which('signtool'):
        raise ValueError('Windows SDK signtool missing. Add it to PATH.')
    check = (r"$cert = Get-ChildItem Cert:\CurrentUser\My -CodeSigningCert | "
             f"Where-Object {{ $_.Thumbprint -eq '{thumbprint}' -and $_.HasPrivateKey "
             "-and $_.NotAfter -gt (Get-Date) -and $_.NotBefore -le (Get-Date) }; "
             "if (!$cert) { exit 1 }")
    if subprocess.run(['powershell.exe', '-NoProfile', '-NonInteractive', '-Command', check]).returncode:
        raise ValueError('No valid matching Windows code-signing certificate and private key. Import the certificate and check the fingerprint.')
    return thumbprint


def one_output(root, pattern):
    matches = list(root.glob(pattern))
    if len(matches) != 1:
        raise RuntimeError(f'Expected one release artifact matching {root / pattern}. Check build and signing logs.')
    return matches[0]


def build(app, platform, package, plan, properties, certificate, *, flutter, network, project_root, steam=None, app_id=None, dll=None):
    title = plan.get('title') or package
    if not isinstance(title, str):
        raise ValueError('The title in manifest.json must be a string.')
    environment = os.environ.copy()
    target = {'android': 'apk', 'ios': 'ipa', 'toy': 'web'}.get(platform, platform)
    options = list(network)
    if plan.get('dimension') in ('2d', '3d'):
        options.append(f'--dart-define=GAME_DIMENSION={plan["dimension"]}')
    if steam:
        options.extend(steam.stage(app, platform, app_id))
        if dll:
            environment['STEAM_API_DLL'] = str(dll)

    if platform == 'android':
        configure_android(app, package, title, network=bool(network))
        environment['SAKURA_ANDROID_PROPERTIES'] = str(properties)
    elif platform in ('ios', 'macos'):
        options.extend(configure_apple(app, platform, package, title, steam=steam is not None,
                                       network=bool(network)))
    elif platform == 'windows':
        configure_windows(app, package, steam)
    elif platform == 'toy':
        toy = load_sdk(project_root, 'bilibiliToy/toy_web.py')
        uv_assets = toy.stage_uv_assets(app)
        toy.stage_dart(app)
        options.extend(toy.BUILD_OPTIONS)
        index = app / 'web/index.html'
        html = set_web_metadata(index.read_text(encoding='utf-8'), title, plan.get('originalDescription') or '')
        index.write_text(toy.prepare_entry(html), encoding='utf-8')
        manifest = app / 'web/manifest.json'
        if manifest.is_file():
            data = read_metadata(manifest)
            data.update(id='./' + package, name=title, short_name=title, start_url='./')
            manifest.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding='utf-8')
    else:
        raise ValueError(f'Unsupported release platform: {platform}')

    subprocess.run([flutter, 'build', target, '--release', *options],
                   cwd=app, env=environment, check=True)
    output = app / 'build'
    if platform == 'android':
        return one_output(output, 'app/outputs/flutter-apk/app-release.apk')
    if platform == 'ios':
        return one_output(output, 'ios/ipa/*.ipa')
    if platform == 'macos':
        bundle = one_output(output, 'macos/Build/Products/Release/*.app')
        if steam:
            steam.verify_macos(bundle, package)
        return bundle
    if platform == 'windows':
        arch = 'x64' if steam else '*'
        exe = one_output(output, f'windows/{arch}/runner/Release/{package}.exe')
        if steam:
            steam.finish_windows(exe.parent, dll)
        subprocess.run(['signtool', 'sign', '/fd', 'SHA256', '/sha1', certificate, str(exe)], check=True)
        if steam:
            subprocess.run(['signtool', 'verify', '/pa', str(exe)], check=True)
        folder = exe.parent
    else:
        folder = output / 'web'
        toy.finish_toy_web(folder, uv_assets)
    return Path(shutil.make_archive(str(output / package), 'zip', root_dir=folder))


def release(args, platform):
    network = network_options(args)
    workspace = (args.workspace or args.project_root or Path.cwd()).resolve()
    # Older commands pass just --workspace Tools/Agent/<copy> from the project root.
    # Never walk up from a staging directory or a skill installation to locate SDKs.
    project_root = args.project_root
    if project_root is None and workspace.is_relative_to(Path.cwd() / 'Tools/Agent'):
        project_root = Path.cwd()
    project_root = (project_root or workspace).resolve()
    steam = None
    app_id = dll = None
    target = platform.removeprefix('steam-')
    if platform.startswith('steam-'):
        steam = load_sdk(project_root, 'GameSteam/steam_release.py')
        app_id = steam.validate_app_id(args.steam_app_id)
        print(f'Steam AppID: {app_id}' + (' (Spacewar test only)' if app_id == 480 else ''), flush=True)
    elif args.steam_app_id is not None:
        raise ValueError('--steam-app-id requires --platform steam-windows or steam-macos.')
    if target in ('ios', 'macos') and sys.platform != 'darwin':
        raise ValueError('Packaging for iOS and macOS requires a Mac with Xcode.')
    if target == 'windows' and sys.platform != 'win32':
        raise ValueError('Packaging for Windows requires Windows with Visual Studio Desktop development with C++.')
    if steam and target == 'windows':
        dll = steam.windows_runtime(os.environ.get('STEAM_API_DLL'))
    project = workspace / 'project'
    temporary = project_root / 'Tools/Agent'
    if temporary.resolve() != temporary:
        raise ValueError(f'Unexpected symlink in temporary directory: {temporary}')
    temporary.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(prefix='release-', dir=temporary) as staging:
        with publication_lock(workspace):
            source, legacy = find_project(workspace)
            manifest = project / 'plans/manifest.json'
            plan = read_metadata(manifest) if manifest.is_file() else {}
            slug = args.project_slug or plan.get('projectSlug')
            package = package_name(slug)
            print(f'Platform: {PLATFORMS[platform]}  Package: {package}', flush=True)
            properties = android_signing(source, package, args) if platform == 'android' else None
            certificate = windows_certificate() if target == 'windows' else None
            flutter = shutil.which('flutter')
            if not flutter:
                raise ValueError('Flutter SDK missing. Add flutter to PATH.')
            staged = Path(staging) / 'project'
            app = copy_project(project, source, staged)
        if legacy:
            prepare = Path(__file__).resolve().parents[2] / 'implement-game/scripts/prepare_config.py'
            subprocess.run([sys.executable, '-B', str(prepare), '--project', str(staged)], check=True)
        artifact = build(app, target, package, plan, properties, certificate,
                         flutter=flutter, network=network, project_root=project_root,
                         steam=steam, app_id=app_id, dll=dll)
        root = args.output_dir or project_root / 'Releases'
        channel = platform + '-test' if app_id == 480 else platform
        directory = root.expanduser().resolve() / slug / channel
        directory.mkdir(parents=True, exist_ok=True)
        destination = directory / datetime.now().strftime('%Y%m%d-%H%M%S-%f')
        result = destination / (package + artifact.suffix)
        # Stage all outputs on the destination volume to avoid partial web or ZIP deliveries.
        with TemporaryDirectory(prefix='.release-', dir=directory) as temp:
            bundle = Path(temp) / 'bundle'
            bundle.mkdir()
            shutil.move(artifact, bundle / result.name)
            if platform == 'toy':
                shutil.move(app / 'build/web', bundle / 'web')
            bundle.rename(destination)
        print(f'Release artifact: {result}')
        if platform == 'toy':
            print(f'Web project: {destination / "web"}')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--platform', choices=PLATFORMS, help='Select interactively if omitted')
    parser.add_argument('--network', choices=('on', 'off'),
                        help='Network multiplayer mode. For off, prepare the offline copy per SKILL.md first')
    parser.add_argument('--gamenet-signal', help='Public HTTPS signaling base URL for --network on')
    parser.add_argument('--gamenet-stun', help='Public stun:host[:port] for --network on')
    parser.add_argument('--workspace', type=Path, help='Source containing project/ (defaults to the project root)')
    parser.add_argument('--project-root', type=Path,
                        help='Root for SDKs, staging and Releases. Run from the repository root for staged copies.')
    parser.add_argument('--project-slug', help='Override projectSlug from the manifest')
    parser.add_argument('--steam-app-id', help='Required for Steam targets. 480 is for Spacewar tests only')
    parser.add_argument('--android-key-properties', type=Path, help='Path to Android release signing properties')
    parser.add_argument('--generate-android-signing', action='store_true',
                        help='Generate and save missing Android signing files only with explicit user approval')
    parser.add_argument('--output-dir', type=Path, help='Output root (defaults to Releases in the workspace)')
    args = parser.parse_args()
    try:
        platform = args.platform or choose_platform()
        release(args, platform)
    except EOFError:
        parser.error('Provide --platform and --network. For on, also provide --gamenet-signal and --gamenet-stun.')
    except subprocess.CalledProcessError as error:
        print(f'Packaging failed. {Path(error.cmd[0]).name} exited with code {error.returncode}. '
              'Check the build log above.', file=sys.stderr)
        return 1
    except (ValueError, OSError, RuntimeError) as error:
        print(f'Release packaging failed: {error}', file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
