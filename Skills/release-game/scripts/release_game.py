#!/usr/bin/env python3
"""将当前 SakuraGame 游戏打包为指定平台的本地 Release 产物。"""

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
from xml.sax.saxutils import escape

from apple_signing import configure_apple

# 与发布流程共用工作区锁、工程定位、归档排除规则和网页元数据处理。
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'publish-game/scripts'))
from archive_game import PACKAGE_EXCLUDES, PLATFORM_EXCLUDES
from publish_game import find_project, publication_lock, read_metadata
from web_metadata import set_web_metadata


PLATFORMS = {
    'android': '安卓', 'ios': 'iOS', 'macos': 'MacOS',
    'windows': 'Windows', 'toy': 'Bilibili Toy',
}

# --workspace 可以指向仅含 project/ 的独立副本，SDK 始终来自脚本所在仓库。
TOY_SDK = Path(__file__).resolve().parents[3] / 'Templates/SDK/bilibiliToy'

ANDROID_KEYSTORE = 'sakuraGame-release.jks'
ANDROID_ALIAS = 'SakuraGame'
ANDROID_PASSWORD = 'wl316214'
ANDROID_PROPERTIES = (
    f'storePassword={ANDROID_PASSWORD}\n'
    f'keyPassword={ANDROID_PASSWORD}\n'
    f'keyAlias={ANDROID_ALIAS}\n'
    f'storeFile={ANDROID_KEYSTORE}\n'
)


def load_toy_sdk():
    entry = TOY_SDK / 'toy_web.py'
    if not entry.is_file():
        raise ValueError(f'缺少 Bilibili Toy 打包脚本：{entry}')
    spec = importlib.util.spec_from_file_location('toy_web', entry)
    sdk = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(sdk)
    return sdk


def choose_platform():
    print('请选择本次打包的平台：')
    for number, label in enumerate(PLATFORMS.values(), 1):
        print(f'{number}. {label}')
    choice = input('输入编号或平台名称：').strip().lower()
    for number, (key, label) in enumerate(PLATFORMS.items(), 1):
        if choice in (str(number), key, label.lower()):
            return key
    raise ValueError('未选择有效平台。')


def package_name(slug):
    if not isinstance(slug, str) or not re.fullmatch(r'[a-z0-9-]+', slug) or not slug.strip('-'):
        raise ValueError('请在 project/plans/manifest.json 填写 projectSlug，或用 '
                         '--project-slug 指定唯一标识（小写字母、数字和连字符）。')
    # 固定字母开头，原始 slug 参与摘要，避免 a-b 和 ab 等归一化后重名。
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

    # 保留 Dart workspace 和 ../packages 相对依赖。解引用链接，避免改到原工程。
    shutil.copytree(project, destination, ignore=ignore)
    return destination / source.relative_to(project)


def replace_setting(path, pattern, value):
    content = path.read_text(encoding='utf-8')
    updated, count = re.subn(pattern, lambda _: value, content, flags=re.MULTILINE)
    if count != 1:
        raise ValueError(f'无法唯一定位模板配置，请检查 {path.name} 中的 {pattern}')
    path.write_text(updated, encoding='utf-8')


def configured_keystore(properties):
    # 同 Gradle 的 Properties.load(InputStream)，相对路径以配置文件所在目录为准。
    text = properties.read_text(encoding='latin-1')
    matches = re.findall(r'^[ \t]*storeFile(?:[ \t]*[=:][ \t]*|[ \t]+)(.*)$', text, re.MULTILINE)
    if not matches or not matches[-1].strip():
        raise ValueError(f'{properties} 缺少 storeFile，请补齐原签名配置。')
    value = re.sub(r'\\u([0-9a-fA-F]{4})|\\(.)',
                   lambda m: chr(int(m[1], 16)) if m[1] else m[2], matches[-1])
    return properties.parent / value


def generate_android_signing(properties, package):
    directory = properties.parent
    keystore = directory / ANDROID_KEYSTORE
    directory.mkdir(mode=0o700, parents=True, exist_ok=True)
    # 在同一文件系统中生成完整文件，再用硬链接独占落盘，避免覆盖已有签名。
    with TemporaryDirectory(prefix='.sign-', dir=directory) as temp:
        key = Path(temp) / ANDROID_KEYSTORE
        config = Path(temp) / 'key.properties'
        if not keystore.is_file():
            keytool = shutil.which('keytool')
            if not keytool and os.getenv('JAVA_HOME'):
                binary = 'keytool.exe' if os.name == 'nt' else 'keytool'
                keytool = shutil.which(str(Path(os.environ['JAVA_HOME']) / 'bin' / binary))
            if not keytool:
                raise ValueError('生成安卓签名需要 JDK 的 keytool，请设置 JAVA_HOME 或加入 PATH。')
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
    print(f'安卓签名已保存，请备份 {keystore} 和 {properties}。', flush=True)


def android_signing(source, package, args):
    requested = (args.android_key_properties or source / 'android/key.properties').expanduser().resolve()
    # project/ 会在新建或重做时被替换，生成的签名按稳定包名保存在工作区外。
    managed = Path.home() / '.sakuragame' / 'android' / package / 'key.properties'
    missing = requested
    if requested.is_file():
        missing = configured_keystore(requested)
        if missing.is_file():
            return requested

    properties = managed
    if not requested.exists() and (requested.parent / ANDROID_KEYSTORE).is_file():
        # 已有同名密钥库时只补配置，绝不重新生成密钥。
        properties = requested
    keystore = properties.parent / ANDROID_KEYSTORE
    if properties.is_file():
        if properties.read_text(encoding='latin-1') != ANDROID_PROPERTIES:
            raise ValueError(f'签名配置与生成规则不一致，请检查原文件 {properties}。')
        if keystore.is_file():
            if args.android_key_properties and requested != managed:
                raise ValueError(f'指定的签名材料缺失：{missing}。如需复用 {managed}，请省略 '
                                 '--android-key-properties。')
            print(f'复用安卓签名：{managed}', flush=True)
            return managed
        missing = keystore

    if keystore.is_file():
        question = f'已存在 {keystore}，是否仅为它生成 {properties}？'
    else:
        question = (f'是否为 {package} 自动生成新的安卓签名文件 {keystore} 和对应的 key.properties？'
                    '若该游戏已发布，新密钥无法替代原密钥进行签名更新。')
    print(f'缺少安卓签名材料：{missing}', flush=True)
    if not args.generate_android_signing:
        try:
            answer = input(f'{question} [y/N] ').strip().casefold()
        except EOFError:
            raise ValueError(f'{question} 请先询问用户，明确确认后再加 --generate-android-signing 重试。') from None
        if answer not in ('y', 'yes', '是', '确认', '同意'):
            raise ValueError('未确认生成，已取消打包。可通过 --android-key-properties 指定原签名配置。')
    generate_android_signing(properties, package)
    return properties


def configure_android(app, package, title):
    gradle = app / 'android/app/build.gradle.kts'
    # 保留 namespace 与 MainActivity 的源码包名。仅 applicationId 决定安装标识。
    replace_setting(gradle, r'applicationId\s*=\s*"[^"]+"', f'applicationId = "{package}"')
    replace_setting(gradle, r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)',
                    'signingConfig = signingConfigs.getByName("sakuraRelease")')
    replace_setting(gradle, r'^    buildTypes\s*\{', '''    signingConfigs {
        create("sakuraRelease") {
            val config = file(requireNotNull(System.getenv("SAKURA_ANDROID_PROPERTIES")))
            val props = Properties()
            config.inputStream().use { props.load(it) }
            fun field(name: String) = props.getProperty(name)?.takeIf { it.isNotBlank() }
                ?: error("安卓 Release 签名配置缺少 $name，请补齐 key.properties")
            val keyFile = config.parentFile.resolve(field("storeFile"))
            require(keyFile.isFile) { "缺少安卓 Release 签名文件，请检查 storeFile: $keyFile" }
            keyAlias = field("keyAlias")
            require(!keyAlias.equals("androiddebugkey", true)) { "请提供正式签名，不能使用调试密钥" }
            keyPassword = field("keyPassword")
            storeFile = keyFile
            storePassword = field("storePassword")
        }
    }

    buildTypes {''')
    text = gradle.read_text(encoding='utf-8')
    if 'import java.util.Properties' not in text:
        gradle.write_text('import java.util.Properties\n\n' + text, encoding='utf-8')
    manifest = app / 'android/app/src/main/AndroidManifest.xml'
    label = escape(title, {'"': '&quot;'})
    replace_setting(manifest, r'android:label="[^"]*"', f'android:label="{label}"')


def windows_certificate():
    thumbprint = os.environ.get('SAKURA_WINDOWS_CERT_SHA1', '').replace(' ', '')
    if not re.fullmatch(r'[0-9a-fA-F]{40}', thumbprint):
        raise ValueError('请将代码签名证书及私钥（如 .pfx）导入当前用户的个人证书库，'
                         '并设置 SAKURA_WINDOWS_CERT_SHA1 为证书指纹。')
    if not shutil.which('signtool'):
        raise ValueError('未找到 Windows SDK 的 signtool，请将其加入 PATH。')
    check = (r"$cert = Get-ChildItem Cert:\CurrentUser\My -CodeSigningCert | "
             f"Where-Object {{ $_.Thumbprint -eq '{thumbprint}' -and $_.HasPrivateKey "
             "-and $_.NotAfter -gt (Get-Date) -and $_.NotBefore -le (Get-Date) }; "
             "if (!$cert) { exit 1 }")
    if subprocess.run(['powershell.exe', '-NoProfile', '-NonInteractive', '-Command', check]).returncode:
        raise ValueError('未找到匹配的有效 Windows 代码签名证书和私钥，请导入证书并核对指纹。')
    return thumbprint


def one_output(root, pattern):
    matches = list(root.glob(pattern))
    if len(matches) != 1:
        raise RuntimeError(f'没有找到唯一的 Release 产物 {root / pattern}，请检查构建和签名日志。')
    return matches[0]


def build(app, platform, package, plan, properties, certificate):
    title = plan.get('title') or package
    if not isinstance(title, str):
        raise ValueError('manifest.json 的 title 必须为字符串。')
    environment = os.environ.copy()
    target = {'android': 'apk', 'ios': 'ipa', 'toy': 'web'}.get(platform, platform)
    options = []
    if plan.get('dimension') in ('2d', '3d'):
        options.append(f'--dart-define=GAME_DIMENSION={plan["dimension"]}')

    if platform == 'android':
        configure_android(app, package, title)
        environment['SAKURA_ANDROID_PROPERTIES'] = str(properties)
    elif platform in ('ios', 'macos'):
        options.extend(configure_apple(app, platform, package, title))
    elif platform == 'windows':
        replace_setting(app / 'windows/CMakeLists.txt', r'set\(BINARY_NAME\s+"[^"]+"\)',
                        f'set(BINARY_NAME "{package}")')
        resource = app / 'windows/runner/Runner.rc'
        for field, value in [('InternalName', package), ('ProductName', package),
                             ('OriginalFilename', package + '.exe'), ('CompanyName', 'SakuraGame')]:
            replace_setting(resource, rf'VALUE "{field}", "[^"]*"', f'VALUE "{field}", "{value}"')
    elif platform == 'toy':
        toy = load_toy_sdk()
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
        raise ValueError(f'不支持的打包平台：{platform}')

    subprocess.run([shutil.which('flutter'), 'build', target, '--release', *options],
                   cwd=app, env=environment, check=True)
    output = app / 'build'
    if platform == 'android':
        return one_output(output, 'app/outputs/flutter-apk/app-release.apk')
    if platform == 'ios':
        return one_output(output, 'ios/ipa/*.ipa')
    if platform == 'macos':
        return one_output(output, 'macos/Build/Products/Release/*.app')
    if platform == 'windows':
        exe = one_output(output, f'windows/*/runner/Release/{package}.exe')
        subprocess.run(['signtool', 'sign', '/fd', 'SHA256', '/sha1', certificate, str(exe)], check=True)
        folder = exe.parent
    else:
        folder = output / 'web'
        toy.finish_toy_web(folder)
    return Path(shutil.make_archive(str(output / package), 'zip', root_dir=folder))


def release(args, platform):
    workspace = args.workspace.resolve()
    if platform in ('ios', 'macos') and sys.platform != 'darwin':
        raise ValueError('iOS 和 MacOS 打包需要装有 Xcode 的 Mac。')
    if platform == 'windows' and sys.platform != 'win32':
        raise ValueError('Windows 打包需要装有 Visual Studio C++ 桌面开发工具的 Windows 主机。')
    project = workspace / 'project'
    temporary = workspace / 'Tools/Agent'
    temporary.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(prefix='release-', dir=temporary) as staging:
        with publication_lock(workspace):
            source, legacy = find_project(workspace)
            manifest = project / 'plans/manifest.json'
            plan = read_metadata(manifest) if manifest.is_file() else {}
            slug = args.project_slug or plan.get('projectSlug')
            package = package_name(slug)
            print(f'平台：{PLATFORMS[platform]}  包名：{package}', flush=True)
            properties = android_signing(source, package, args) if platform == 'android' else None
            certificate = windows_certificate() if platform == 'windows' else None
            if not shutil.which('flutter'):
                raise ValueError('未找到 Flutter SDK，请将 flutter 加入 PATH。')
            staged = Path(staging) / 'project'
            app = copy_project(project, source, staged)
        if legacy:
            prepare = Path(__file__).resolve().parents[2] / 'implement-game/scripts/prepare_config.py'
            subprocess.run([sys.executable, '-B', str(prepare), '--project', str(staged)], check=True)
        artifact = build(app, platform, package, plan, properties, certificate)
        root = args.output_dir or workspace / 'Releases'
        directory = root.expanduser().resolve() / slug / platform
        directory.mkdir(parents=True, exist_ok=True)
        destination = directory / datetime.now().strftime('%Y%m%d-%H%M%S-%f')
        result = destination / (package + artifact.suffix)
        # 在目标磁盘上备齐产物后再整体交付，避免只留下 ZIP 或不完整的 Web 目录。
        with TemporaryDirectory(prefix='.release-', dir=directory) as temp:
            bundle = Path(temp) / 'bundle'
            bundle.mkdir()
            shutil.move(artifact, bundle / result.name)
            if platform == 'toy':
                shutil.move(app / 'build/web', bundle / 'web')
            bundle.rename(destination)
        print(f'Release 产物：{result}')
        if platform == 'toy':
            print(f'Web 项目：{destination / "web"}')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--platform', choices=PLATFORMS, help='省略时交互选择')
    parser.add_argument('--workspace', type=Path, default=Path.cwd(), help='SakuraGame 仓库根目录')
    parser.add_argument('--project-slug', help='覆盖清单中的 projectSlug')
    parser.add_argument('--android-key-properties', type=Path, help='安卓正式签名配置文件路径')
    parser.add_argument('--generate-android-signing', action='store_true',
                        help='仅在用户已明确同意后使用，缺少安卓签名时生成并保存')
    parser.add_argument('--output-dir', type=Path, help='指定产物根目录（默认为工作区下的 Releases）')
    args = parser.parse_args()
    try:
        platform = args.platform or choose_platform()
        release(args, platform)
    except EOFError:
        parser.error('请先选择平台，再通过 --platform 指定。')
    except subprocess.CalledProcessError as error:
        print(f'Release 打包失败，{Path(error.cmd[0]).name} 退出码 {error.returncode}。'
              '请根据上方构建日志处理。', file=sys.stderr)
        return 1
    except (ValueError, OSError, RuntimeError) as error:
        print(f'Release 打包失败：{error}', file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
