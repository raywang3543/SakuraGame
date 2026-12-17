#!/usr/bin/env python3
"""Bundle a curated gdd-make delivery directory and verify the archive before publishing."""

import argparse
import hashlib
import os
from pathlib import Path
import tempfile
import unicodedata
import zipfile


GDD_ROOT = Path(__file__).resolve().parents[3] / "GDDs"
MANIFEST = "SHA256SUMS.txt"


def digest(stream):
    checksum = hashlib.sha256()
    for block in iter(lambda: stream.read(1024 * 1024), b""):
        checksum.update(block)
    return checksum.hexdigest()


def collect(root):
    files = {}
    seen = {MANIFEST.casefold()}
    for folder, dirs, names in os.walk(root, onerror=raise_io_error):
        for name in dirs + names:
            path = Path(folder) / name
            if path.is_symlink():
                raise ValueError(f"请用项目内的真实文件替代符号链接：{path}")
            if name in (".DS_Store", "Thumbs.db") or name.startswith("._"):
                if path.is_file():
                    continue
            if name.startswith(".") or any(c in name for c in "\\\r\n"):
                raise ValueError(f"请检查隐藏项或异常文件名：{path}")
            relative = path.relative_to(root).as_posix()
            key = unicodedata.normalize("NFC", relative).casefold()
            if key in seen:
                raise ValueError(f"重名路径或保留的校验文件名：{relative}")
            seen.add(key)
            if path.is_dir():
                continue
            if not path.is_file():
                raise ValueError(f"不支持的文件类型：{path}")
            files[relative] = path
    if not files:
        raise ValueError("交付目录中没有可打包的文件")
    return sorted(files.items())


def raise_io_error(error):
    raise error


def package(source, target, replace):
    if source.is_symlink() or not source.is_dir():
        raise ValueError("请选择实际交付目录")
    root = source.resolve()
    if not root.name or root.name.startswith(".") or any(c in root.name for c in "\\\r\n"):
        raise ValueError("请选择具名、非隐藏的交付目录")
    if target is None:
        project = root.parent
        if project.parent != GDD_ROOT.resolve():
            raise ValueError("默认打包请使用 GDDs/<项目名>/交付资料，或显式指定目标 ZIP 路径")
        target = project / f"{project.name}_开发资料.zip"
    if target.is_symlink() or target.suffix.lower() != ".zip":
        raise ValueError("输出应为普通 ZIP 文件路径")
    out = target.resolve()
    if root in out.parents or root == out:
        raise ValueError("目标 ZIP 必须位于交付目录外")
    if out.exists() and not replace:
        raise ValueError("目标已存在，仅在确定要更新该包时使用 --replace")
    files = collect(root)
    folder = root.name + "/"
    checksums = {}
    with tempfile.TemporaryDirectory(dir=out.parent) as temp:
        archive = Path(temp) / "bundle.zip"
        with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as bundle:
            for name, path in files:
                with path.open("rb") as stream:
                    checksums[name] = digest(stream)
                bundle.write(path, folder + name)
            manifest = "".join(f"{value}  {key}\n" for key, value in checksums.items())
            bundle.writestr(folder + MANIFEST, manifest.encode("utf-8"))
        with zipfile.ZipFile(archive) as bundle:
            if bundle.read(folder + MANIFEST) != manifest.encode("utf-8"):
                raise ValueError("清单校验失败")
            for name, expected in checksums.items():
                with bundle.open(folder + name) as stream:
                    if digest(stream) != expected:
                        raise ValueError(f"文件发生变化或校验失败：{name}")
        if replace:
            os.replace(archive, out)
        else:
            os.link(archive, out)
    print(f"已打包并校验 {len(files)} 个文件，另附 {MANIFEST}。输出至 {out}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="已整理好的独立交付目录")
    parser.add_argument("target", nargs="?", type=Path, help="默认输出到 GDDs/<项目名>/<项目名>_开发资料.zip")
    parser.add_argument("--replace", action="store_true", help="校验后更新已有交付包")
    args = parser.parse_args()
    try:
        package(args.source, args.target, args.replace)
    except (ValueError, OSError, zipfile.BadZipFile) as exc:
        parser.error(str(exc))
