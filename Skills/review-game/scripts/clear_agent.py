#!/usr/bin/env python3
"""Clear Tools/Agent/ after review, publication, or demo work, keeping the directory itself."""

import argparse
from pathlib import Path
import shutil
import subprocess
import sys


AGENT = Path(__file__).resolve().parents[3] / 'Tools/Agent'


def clear_agent():
    if AGENT.resolve() != AGENT:
        raise ValueError('Cleanup canceled because Tools or Tools/Agent is a symlink.')
    if not AGENT.exists():
        return

    # Other games may still have preview servers using this temporary directory.
    processes = subprocess.check_output(['ps', '-axww', '-o', 'pid=,command='],
                                        text=True, errors='replace')
    for line in processes.splitlines():
        if ' -m http.server ' in line and f' --directory {AGENT}/' in line:
            raise RuntimeError(f'Preview server PID {line.split()[0]} is still using Tools/Agent/. Cleanup canceled.')

    for entry in AGENT.iterdir():
        if entry.is_symlink() or not entry.is_dir():
            entry.unlink()
        else:
            shutil.rmtree(entry)
    if any(AGENT.iterdir()):
        raise RuntimeError('Tools/Agent/ still contains files after cleanup.')


def main():
    argparse.ArgumentParser(description=__doc__).parse_args()
    try:
        clear_agent()
    except (OSError, ValueError, RuntimeError, subprocess.CalledProcessError) as error:
        print(f'Cleanup failed: {error}', file=sys.stderr)
        return 1
    print('Tools/Agent/ is empty or absent.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
