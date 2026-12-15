#!/usr/bin/env python3
"""验收、发布或演示收尾时清空仓库的 Tools/Agent/，保留目录本身。"""

import argparse
from pathlib import Path
import shutil
import subprocess
import sys


AGENT = Path(__file__).resolve().parents[3] / 'Tools/Agent'


def clear_agent():
    if AGENT.resolve() != AGENT:
        raise ValueError('Tools 或 Tools/Agent 是符号链接，已取消清理。')
    if not AGENT.exists():
        return

    # 其他游戏的试玩服务可能仍在使用同一临时目录。
    processes = subprocess.check_output(['ps', '-axww', '-o', 'pid=,command='],
                                        text=True, errors='replace')
    for line in processes.splitlines():
        if ' -m http.server ' in line and f' --directory {AGENT}/' in line:
            raise RuntimeError(f'试玩服务 PID {line.split()[0]} 仍在使用 Tools/Agent/，已取消清理。')

    for entry in AGENT.iterdir():
        if entry.is_symlink() or not entry.is_dir():
            entry.unlink()
        else:
            shutil.rmtree(entry)
    if any(AGENT.iterdir()):
        raise RuntimeError('清理后 Tools/Agent/ 仍有内容。')


def main():
    argparse.ArgumentParser(description=__doc__).parse_args()
    try:
        clear_agent()
    except (OSError, ValueError, RuntimeError, subprocess.CalledProcessError) as error:
        print(f'清理失败：{error}', file=sys.stderr)
        return 1
    print('Tools/Agent/ 已清空或不存在。')
    return 0


if __name__ == '__main__':
    sys.exit(main())
