#!/usr/bin/env python3
"""Calculate game, trailer or GDD budgets in seconds without writing files."""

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

# Production and review stages are all percentages of the same total.
PRODUCTION = {
    "pv": (
        {"footage": 10, "storyboard": 10, "roughCut": 15, "fineCut": 15,
         "mixAndExport": 10, "revisionsAndDelivery": 15},
        {"planning": 3, "roughCut": 5, "fineCut": 7, "final": 10},
    ),
    "gdd": (
        {"brief": 5, "representativeScene": 15, "systemsAndData": 20,
         "artAndFlows": 20, "handoffAndLayout": 10, "revisionsAndDelivery": 10},
        {"representativeScene": 5, "fullDraft": 10, "recheck": 5},
    ),
}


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


def calculate(total, *, profile="game", work_used=0, review_used=0,
              work_extra=0, review_extra=0, round_number=1):
    if min(work_used, review_used, work_extra, review_extra) < 0 or round_number < 1:
        raise ValueError("Use nonnegative seconds and a positive round number")
    if total is not None and (type(total) is not int or total <= 0):
        raise ValueError("Expected a positive whole number of seconds")
    if profile == "game":
        work_shares, review_share = WORK, REVIEW
    else:
        work_shares, checks = PRODUCTION[profile]
        review_share = sum(checks.values())
        if round_number > len(checks):
            raise ValueError("Use the original review stage number for a recheck")
    result = {
        "totalSeconds": total,
        "sharesPercent": {**work_shares, "review": review_share},
        "workUsed": work_used,
        "reviewUsed": review_used,
        "round": round_number,
    }
    if profile != "game":
        current = list(checks)[round_number - 1]
        result.update(profile=profile, reviewSharesPercent=checks, reviewStage=current)
    if total is None:
        return {**result, "unlimited": True}

    review = total * review_share // 100
    work = total - review
    stages = allocate(total, work_shares, work)
    if profile == "game":
        share = ROUND_SHARES[min(round_number, len(ROUND_SHARES)) - 1]
        planned = (total * share + 9999) // 10000
    else:
        result["reviewStageSeconds"] = allocate(total, checks, review)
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
    parser.add_argument("--profile", choices=("game", *PRODUCTION), default="game")
    parser.add_argument("--manifest", type=Path, help="Game manifest (game only)")
    parser.add_argument("--budget", help="PV or GDD: 30m, 1h, 5h, unlimited or custom seconds")
    parser.add_argument("--round-number", type=int, default=1)
    for name in ("work-used", "review-used", "work-extra", "review-extra"):
        parser.add_argument("--" + name, type=int, default=0)
    args = vars(parser.parse_args())
    path, budget = args.pop("manifest"), args.pop("budget")
    try:
        if args["profile"] == "game":
            if budget is not None:
                parser.error("The game profile reads question 10 from the manifest")
            path = path or Path("project/plans/manifest.json")
            total = read_total(json.loads(path.read_text(encoding="utf-8")))
        else:
            if path is not None or not budget:
                parser.error("PV and GDD require --budget and do not use --manifest")
            total = PRESETS[budget] if budget in PRESETS else int(budget)
        result = calculate(total, **args)
    except (KeyError, TypeError, ValueError, OSError) as error:
        parser.error(f"Check the {args['profile']} budget and timing arguments: {error}")
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
