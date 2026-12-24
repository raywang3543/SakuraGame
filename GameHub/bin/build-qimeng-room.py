"""Compile the room service from a restored project, outside Flutter's app hooks."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory
from urllib.parse import urljoin


def build(project):
    config = project / '.dart_tool/package_config.json'
    if not config.is_file():
        sys.exit(f'请先在 {project / "game"} 运行 flutter pub get')
    packages = []
    for pkg in json.loads(config.read_text(encoding='utf-8'))['packages']:
        if pkg['name'] in {'game', 'crypto', 'typed_data', 'vector_math', 'collection', 'meta'}:
            pkg['rootUri'] = urljoin(config.as_uri(), pkg['rootUri'])
            packages.append(pkg)
    runtime = Path(__file__).resolve().parents[1] / '.runtime'
    runtime.mkdir(exist_ok=True)
    binary = 'qimeng-room.exe' if os.name == 'nt' else 'qimeng-room'
    with TemporaryDirectory(dir=runtime) as temp:
        stage = Path(temp)
        shutil.copyfile(project / 'game/bin/room_server.dart', stage / 'room_server.dart')
        (stage / 'server.json').write_text(json.dumps(dict(configVersion=2, packages=packages)), encoding='utf-8')
        subprocess.run(['dart', 'compile', 'exe', '-p', 'server.json', 'room_server.dart',
                        '-o', binary], cwd=stage, check=True)
        (stage / binary).replace(runtime / binary)
    print(runtime / binary)


if __name__ == '__main__':
    build(Path(sys.argv[1]).resolve())
