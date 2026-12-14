"""在临时工程中为 Runner 的 Release 配置本机已有的 Apple 分发签名。"""

from datetime import datetime, timezone
import hashlib
import os
from pathlib import Path
import plistlib
import re
import subprocess


def identities(platform):
    output = subprocess.check_output(['security', 'find-identity', '-v', '-p', 'codesigning'],
                                     text=True)
    prefixes = ('Apple Distribution:', 'iPhone Distribution:') if platform == 'ios' else (
        'Developer ID Application:',)
    selected = os.getenv('SAKURA_APPLE_CERT_SHA1', '').strip().upper()
    matches = {}
    for fingerprint, label in re.findall(r'([A-F0-9a-f]{40})\s+"([^"]+)"', output):
        if not label.startswith(prefixes) or (selected and fingerprint.upper() != selected):
            continue
        team = re.search(r'\(([A-Z0-9]{10})\)$', label)
        if team:
            matches[fingerprint.upper()] = (label, team[1])
    if not matches:
        raise ValueError(f'钥匙串中没有匹配的 {prefixes[0][:-1]} 证书和私钥。'
                         '请导入该项目的分发签名（如 .p12），并核对 SAKURA_APPLE_CERT_SHA1。')
    return matches


def ios_signing(package, certificates):
    library = Path.home() / 'Library'
    directories = [library / 'Developer/Xcode/UserData/Provisioning Profiles',
                   library / 'MobileDevice/Provisioning Profiles']
    selected = os.getenv('SAKURA_IOS_PROFILE_UUID', '').strip().upper()
    matches = {}
    for directory in directories:
        for path in directory.glob('*.mobileprovision'):
            result = subprocess.run(['security', 'cms', '-D', '-i', str(path)],
                                    capture_output=True)
            if result.returncode:
                continue
            try:
                profile = plistlib.loads(result.stdout)
            except plistlib.InvalidFileException:
                continue
            uuid = profile.get('UUID', '')
            if not uuid or (selected and uuid.upper() != selected):
                continue
            expiry = profile.get('ExpirationDate')
            entitlements = profile.get('Entitlements', {})
            if (not expiry or expiry.replace(tzinfo=timezone.utc) <= datetime.now(timezone.utc)
                    or entitlements.get('get-task-allow') or 'iOS' not in profile.get('Platform', [])):
                continue
            bundle = entitlements.get('application-identifier', '').partition('.')[2]
            if bundle != package and not (bundle.endswith('*') and package.startswith(bundle[:-1])):
                continue
            for certificate in profile.get('DeveloperCertificates', []):
                fingerprint = hashlib.sha1(certificate).hexdigest().upper()
                if fingerprint not in certificates:
                    continue
                label, team = certificates[fingerprint]
                if team not in profile.get('TeamIdentifier', []):
                    continue
                method = 'app-store-connect'
                if profile.get('ProvisionsAllDevices'):
                    method = 'enterprise'
                elif profile.get('ProvisionedDevices'):
                    method = 'release-testing'
                matches[uuid, fingerprint] = (label, team, {
                    'method': method, 'destination': 'export', 'teamID': team,
                    'signingStyle': 'manual', 'signingCertificate': fingerprint,
                    'provisioningProfiles': {package: uuid},
                    'manageAppVersionAndBuildNumber': False,
                })
    if not matches:
        raise ValueError(f'未找到与 {package} 和分发证书匹配的有效 iOS 描述文件。'
                         '请在 Xcode 中安装对应的 .mobileprovision，并核对 SAKURA_IOS_PROFILE_UUID。')
    if len(matches) > 1:
        raise ValueError('存在多个匹配的 iOS 签名组合。请设置 SAKURA_IOS_PROFILE_UUID 和 '
                         'SAKURA_APPLE_CERT_SHA1 选择描述文件和证书。')
    return next(iter(matches.values()))


def configure_runner(root, settings):
    # 只改应用的 Release，保留工程级配置、RunnerTests 和 Flutter Assemble。
    project = root / 'Runner.xcodeproj/project.pbxproj'
    text = project.read_text(encoding='utf-8')
    blocks = re.finditer(r'buildSettings = \{\n(.*?)\n\t\t\t\};\n\t\t\tname = (\w+);',
                         text, re.DOTALL)
    runner = [block for block in blocks if block[2] == 'Release'
              and 'INFOPLIST_FILE = Runner/Info.plist;' in block[1]]
    if len(runner) != 1:
        raise ValueError(f'无法定位 {root.name} Runner 的 Release 配置，请检查 Xcode 工程结构。')
    block = runner[0]
    body = block[1]
    for key, value in settings.items():
        body = re.sub(rf'^\s*{key}\s*=.*?;\n?', '', body, flags=re.MULTILINE)
        value = value.replace('\\', '\\\\').replace('"', '\\"')
        body += f'\n\t\t\t\t{key} = "{value}";'
    project.write_text(text[:block.start(1)] + body + text[block.end(1):], encoding='utf-8')


def configure_apple(app, platform, package, title):
    certificates = identities(platform)
    options = []
    settings = {'PRODUCT_BUNDLE_IDENTIFIER': package, 'CODE_SIGN_STYLE': 'Manual'}
    if platform == 'ios':
        label, team, export = ios_signing(package, certificates)
        settings['PROVISIONING_PROFILE_SPECIFIER'] = export['provisioningProfiles'][package]
        path = app.parent / 'ExportOptions.plist'
        path.write_bytes(plistlib.dumps(export))
        options.append(f'--export-options-plist={path}')
    else:
        if len(certificates) != 1:
            raise ValueError('存在多个 Developer ID Application 签名，请设置 SAKURA_APPLE_CERT_SHA1。')
        label, team = next(iter(certificates.values()))
        settings['ENABLE_HARDENED_RUNTIME'] = 'YES'
    settings.update(DEVELOPMENT_TEAM=team, CODE_SIGN_IDENTITY=label)
    root = app / platform
    configure_runner(root, settings)
    info = root / 'Runner/Info.plist'
    data = plistlib.loads(info.read_bytes())
    data['CFBundleDisplayName'] = title
    info.write_bytes(plistlib.dumps(data, sort_keys=False))
    return options
