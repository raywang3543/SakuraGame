#!/usr/bin/env python3
"""Recreate the project directory in the workspace and copy the game template."""

import argparse
from pathlib import Path
import shutil


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--workspace", type=Path, default=Path.cwd())
    workspace = parser.parse_args().workspace.resolve()
    source = workspace / "Templates/project/game"
    project = workspace / "project"

    if not source.is_dir():
        parser.error(f"Template directory not found: {source}")
    if project.is_symlink():
        project.unlink()
    elif project.exists():
        shutil.rmtree(project)
    project.mkdir()
    shutil.copytree(source, project / "game", symlinks=True)
    print(project / "game")


if __name__ == "__main__":
    main()
