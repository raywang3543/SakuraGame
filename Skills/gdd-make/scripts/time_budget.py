#!/usr/bin/env python3
"""Calculate GDD production and review budgets in seconds without writing files."""

import argparse
import json

PRESETS = {"30m": 1800, "1h": 3600, "5h": 18000, "unlimited": None}
# All stages are percentages of the total budget in SKILL.md.
WORK = {
    "brief": 5,
    "representativeScene": 15,
    "systemsAndData": 20,
    "artAndFlows": 20,
    "handoffAndLayout": 10,
    "revisionsAndDelivery": 10,
}
REVIEW_STAGES = {
    "representativeScene": 5,
    "fullDraft": 10,
    "recheck": 5,
}
REVIEW = sum(REVIEW_STAGES.values())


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
    if round_number > len(REVIEW_STAGES):
        raise ValueError("Use the original review stage number for a recheck")
    current = list(REVIEW_STAGES)[round_number - 1]
    result = {
        "totalSeconds": total,
        "sharesPercent": {**WORK, "review": REVIEW},
        "workUsed": work_used,
        "reviewUsed": review_used,
        "round": round_number,
        "profile": "gdd",
        "reviewSharesPercent": REVIEW_STAGES.copy(),
        "reviewStage": current,
    }
    if total is None:
        return {**result, "unlimited": True}

    review = total * REVIEW // 100
    work = total - review
    stages = allocate(total, WORK, work)
    result["reviewStageSeconds"] = allocate(total, REVIEW_STAGES, review)
    planned = result["reviewStageSeconds"][current]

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
    parser.add_argument("--budget", required=True,
                        help="30m, 1h, 5h, unlimited or custom seconds")
    parser.add_argument("--round-number", type=int, default=1)
    for name in ("work-used", "review-used", "work-extra", "review-extra"):
        parser.add_argument("--" + name, type=int, default=0)
    args = vars(parser.parse_args())
    budget = args.pop("budget")
    try:
        total = PRESETS[budget] if budget in PRESETS else int(budget)
        result = calculate(total, **args)
    except ValueError as error:
        parser.error(f"Check the GDD budget and timing arguments: {error}")
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
