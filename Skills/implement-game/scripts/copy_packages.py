#!/usr/bin/env python3
"""Copy selected Flutter package templates into missing local package paths."""

import argparse
from contextlib import ExitStack
from pathlib import Path
import re
import shutil
import sys
from tempfile import TemporaryDirectory

# Share the workspace lock used when archiving or restoring project/.
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "remake-game/scripts"))
from remake_game import working_project_lock

IGNORE = shutil.ignore_patterns(
    ".git", ".DS_Store", ".dart_tool", ".flutter-plugins", ".flutter-plugins-dependencies",
    "build", "coverage", "pubspec.lock",
)


def read_plugin_directories(plan):
    lines = iter(plan.read_text(encoding="utf-8").splitlines())
    for line in lines:
        if line.strip().lstrip("|").split("|", 1)[0].strip() in {"Package", "包名"}:
            break
    else:
        return

    next(lines, None)  # Markdown table separator
    for line in lines:
        line = line.strip()
        if not line.startswith("|"):
            break
        package_cell = re.split(r"(?<!\\)\|", line[1:], maxsplit=1)[0]
        directory = re.search(r"(?:^|[（(\s])(?:[Dd]irectory|目录)\s*[:：]?\s*`?([A-Za-z0-9_./-]+)`?(?=$|[\s）)])", package_cell)
        if directory:
            yield directory[1]


def package_paths(directories):
    relative_paths = set()
    for directory in directories:
        relative = Path(directory)
        if relative.is_absolute() or not relative.parts or ".." in relative.parts:
            raise ValueError(f"Expected a relative path under the template directory: {directory}")
        relative_paths.add(relative)

    return sorted(relative_paths, key=lambda path: (len(path.parts), path))


def rebase_guide_links(staged, relative):
    """Copied packages sit one level closer to Books than their templates."""
    prefix = b"](" + b"../" * (2 + len(relative.parts))
    old = prefix + b"../Books/packages/"
    new = prefix + b"Books/packages/"
    for readme in staged.glob("README*.md"):
        if readme.is_symlink() or not readme.is_file():
            continue
        content = readme.read_bytes()
        if old in content:
            readme.write_bytes(content.replace(old, new))


def copy_packages(workspace, dry_run):
    project = workspace / "project"
    if not project.is_dir() or project.is_symlink():
        raise ValueError(f"Local game project directory not found: {project}")
    plugin_plan = project / "plans/plugin-plan.md"
    templates = (workspace / "Templates/project/packages").resolve()
    packages = project / "packages"
    if packages.is_symlink() or (packages.exists() and not packages.is_dir()):
        raise ValueError(f"Invalid plugin directory: {packages}")

    installs = []
    for relative in package_paths(read_plugin_directories(plugin_plan)):
        source = templates / relative
        target = packages / relative
        if target.exists() or target.is_symlink():
            print(f"Skipping existing plugin {target.relative_to(workspace)}")
            continue
        if target.resolve() != target:
            raise ValueError(f"Plugin destination traverses a symlink: {target}")
        if not source.resolve().is_relative_to(templates) or not (source / "pubspec.yaml").is_file():
            raise ValueError(f"Valid plugin template not found: {source}")
        if any(parent in target.parents for _, parent in installs):
            print(f"Included with parent directory {target.relative_to(workspace)}")
            continue
        print(f"{'Would copy' if dry_run else 'Copying'} {relative} → {target.relative_to(workspace)}")
        installs.append((source, target))
    if dry_run or not installs:
        return

    packages.mkdir(exist_ok=True)
    with TemporaryDirectory(prefix=".copy-packages-", dir=packages) as temporary:
        staging = Path(temporary)
        for source, target in installs:
            staged = staging / target.relative_to(packages)
            shutil.copytree(source, staged, symlinks=True, ignore=IGNORE)
            rebase_guide_links(staged, target.relative_to(packages))

        with ExitStack() as rollback:
            for _, target in installs:
                staged = staging / target.relative_to(packages)
                target.parent.mkdir(parents=True, exist_ok=True)
                if target.exists() or target.is_symlink():
                    raise FileExistsError(f"Destination appeared during copy: {target}")
                staged.rename(target)
                rollback.callback(target.rename, staged)
            rollback.pop_all()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--workspace", type=Path, default=Path.cwd(), help="Workspace root (defaults to the current directory)")
    parser.add_argument("--dry-run", action="store_true", help="Preview which plugins would be copied or skipped")
    args = parser.parse_args()
    try:
        workspace = args.workspace.resolve()
        if args.dry_run:
            copy_packages(workspace, dry_run=True)
        else:
            with working_project_lock(workspace):
                copy_packages(workspace, dry_run=False)
    except (OSError, RuntimeError, ValueError) as error:
        parser.exit(1, f"Plugin copy failed: {error}\n")


if __name__ == "__main__":
    main()
