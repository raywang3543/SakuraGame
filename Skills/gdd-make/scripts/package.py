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
                raise ValueError(f"Replace this symlink with a real file in the project: {path}")
            if name in (".DS_Store", "Thumbs.db") or name.startswith("._"):
                if path.is_file():
                    continue
            if name.startswith(".") or any(c in name for c in "\\\r\n"):
                raise ValueError(f"Check for a hidden item or invalid filename: {path}")
            relative = path.relative_to(root).as_posix()
            key = unicodedata.normalize("NFC", relative).casefold()
            if key in seen:
                raise ValueError(f"Duplicate path or reserved checksum filename: {relative}")
            seen.add(key)
            if path.is_dir():
                continue
            if not path.is_file():
                raise ValueError(f"Unsupported file type: {path}")
            files[relative] = path
    if not files:
        raise ValueError("No files to package in the delivery directory")
    return sorted(files.items())


def raise_io_error(error):
    raise error


def package(source, target, replace):
    if source.is_symlink() or not source.is_dir():
        raise ValueError("Select an existing delivery directory")
    root = source.resolve()
    if not root.name or root.name.startswith(".") or any(c in root.name for c in "\\\r\n"):
        raise ValueError("Select a named, non-hidden delivery directory")
    if target is None:
        project = root.parent
        if project.parent != GDD_ROOT.resolve():
            raise ValueError("Use a delivery folder under GDDs/<project-name>/ or specify a target ZIP path")
        target = project / f"{project.name}_开发资料.zip"
    if target.is_symlink() or target.suffix.lower() != ".zip":
        raise ValueError("The output must be a regular ZIP file")
    out = target.resolve()
    if root in out.parents or root == out:
        raise ValueError("The target ZIP must be outside the delivery directory")
    if out.exists() and not replace:
        raise ValueError("Target already exists. Use --replace only to update this package")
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
                raise ValueError("Manifest verification failed")
            for name, expected in checksums.items():
                with bundle.open(folder + name) as stream:
                    if digest(stream) != expected:
                        raise ValueError(f"File changed or failed verification: {name}")
        if replace:
            os.replace(archive, out)
        else:
            os.link(archive, out)
    print(f"Packaged and verified {len(files)} files plus {MANIFEST}. Saved to {out}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="Prepared standalone delivery directory")
    parser.add_argument("target", nargs="?", type=Path, help="Destination ZIP (defaults to a project-named archive in the parent directory)")
    parser.add_argument("--replace", action="store_true", help="Update the existing package after verification")
    args = parser.parse_args()
    try:
        package(args.source, args.target, args.replace)
    except (ValueError, OSError, zipfile.BadZipFile) as exc:
        parser.error(str(exc))
