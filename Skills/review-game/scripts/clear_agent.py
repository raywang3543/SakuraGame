#!/usr/bin/env python3
"""Clear Tools/Agent/ after review, publication, or demo work, keeping the directory itself."""

import argparse
from pathlib import Path
import shutil
import subprocess
import sys


def clear_agent(workspace):
    agent = workspace.resolve() / 'Tools/Agent'
    if agent.resolve() != agent:
        raise ValueError('Cleanup canceled because Tools or Tools/Agent is a symlink.')
    if not agent.exists():
        return

    active = agent / '.active'
    if active.is_symlink() or (active.is_dir() and any(active.iterdir())):
        raise RuntimeError('Active registrations in Tools/Agent/.active. Cleanup canceled.')

    # Other games may still have preview servers using this temporary directory.
    processes = subprocess.check_output(['ps', '-axww', '-o', 'pid=,command='],
                                        text=True, errors='replace')
    for line in processes.splitlines():
        if ' -m http.server ' in line and f' --directory {agent}/' in line:
            raise RuntimeError(f'Preview server PID {line.split()[0]} is still using Tools/Agent/. Cleanup canceled.')

    for entry in agent.iterdir():
        if entry.is_symlink() or not entry.is_dir():
            entry.unlink()
        else:
            shutil.rmtree(entry)
    if any(agent.iterdir()):
        raise RuntimeError('Tools/Agent/ still contains files after cleanup.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--workspace', type=Path, help='Repository root (defaults to the current repository)')
    args = parser.parse_args()
    try:
        workspace = args.workspace or Path.cwd()
        if args.workspace is None and not (workspace / 'AGENTS.md').is_file():
            raise ValueError('Run from the repository root or specify --workspace explicitly.')
        clear_agent(workspace)
    except (OSError, ValueError, RuntimeError, subprocess.CalledProcessError) as error:
        print(f'Cleanup failed: {error}', file=sys.stderr)
        return 1
    print('Tools/Agent/ is empty or absent.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
