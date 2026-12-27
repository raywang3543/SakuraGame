#!/usr/bin/env python3
"""Calculate game development and review budgets in seconds without writing files."""

import argparse
import json
from pathlib import Path

PRESETS = {"30m": 1800, "1h": 3600, "5h": 18000, "unlimited": None}
WORK = {
    "planning": 5,
    "gameplay": 20,
    "art": 25,
    "audio": 5,
    "polish": 10,
    "testing": 10,
    "fixes": 10,
}
REVIEW = 15
# Hundredths of a percentage point of the whole effort.
ROUND_SHARES = (750, 375, 225, 150)


def read_total(manifest):
    answer = manifest["developmentTime"]
    option, total = answer["option"], answer["totalSeconds"]
    if option != "custom" and (option not in PRESETS or PRESETS[option] != total):
        raise ValueError("Unknown or mismatched developmentTime preset")
    if option != "unlimited" and (type(total) is not int or total <= 0):
        raise ValueError("Expected a positive whole number of seconds")
    return total


def allocate(total, shares, limit):
    """Distribute fractional seconds by largest remainder, breaking ties in table order."""
    stages = {name: total * percent // 100 for name, percent in shares.items()}
    by_remainder = sorted(shares, key=lambda name: total * shares[name] % 100, reverse=True)
    for name in by_remainder[:limit - sum(stages.values())]:
        stages[name] += 1
    return stages


def calculate(total, *, work_used=0, review_used=0,
              work_extra=0, review_extra=0, round_number=1):
    if min(work_used, review_used, work_extra, review_extra) < 0 or round_number < 1:
        raise ValueError("Use nonnegative seconds and a positive round number")
    if total is not None and (type(total) is not int or total <= 0):
        raise ValueError("Expected a positive whole number of seconds")
    result = {
        "totalSeconds": total,
        "sharesPercent": {**WORK, "review": REVIEW},
        "workUsed": work_used,
        "reviewUsed": review_used,
        "round": round_number,
    }
    if total is None:
        return {**result, "unlimited": True}

    review = total * REVIEW // 100
    work = total - review
    stages = allocate(total, WORK, work)
    share = ROUND_SHARES[min(round_number, len(ROUND_SHARES)) - 1]
    planned = (total * share + 9999) // 10000

    remaining = max(0, review + review_extra - review_used)
    target = min(remaining, planned)
    hard = min(remaining, 2 * target)
    return {
        **result,
        "stageSeconds": {**stages, "review": review},
        "workLimit": work + work_extra,
        "reviewLimit": review + review_extra,
        "workRemaining": max(0, work + work_extra - work_used),
        "reviewRemaining": remaining,
        "targetOffset": target,
        "stopTestingOffset": hard * 5 // 6,
        "hardOffset": hard,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", type=Path, default=Path("project/plans/manifest.json"),
                        help="Game manifest containing the development time budget")
    parser.add_argument("--round-number", type=int, default=1)
    for name in ("work-used", "review-used", "work-extra", "review-extra"):
        parser.add_argument("--" + name, type=int, default=0)
    args = vars(parser.parse_args())
    path = args.pop("manifest")
    try:
        total = read_total(json.loads(path.read_text(encoding="utf-8")))
        result = calculate(total, **args)
    except (KeyError, TypeError, ValueError, OSError) as error:
        parser.error(f"Check the game budget and timing arguments: {error}")
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
