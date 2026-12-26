"""Match a public game, assemble submission fields or resume a *known* BV. No uploads."""
import argparse
import json
import re
import subprocess
import sys
import unicodedata
from urllib.parse import urlsplit

TOY_TAG = "bilibilitoy"
TOY_TOPIC = "哔哩哔哩Toy创意挑战"
TOY_TOPIC_ID = 1346285


def toy(*args):
    cmd = ["toy", *map(str, args), "--json"]
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=40)
    try:
        data = json.loads(r.stdout)
    except ValueError:
        raise ValueError("Invalid JSON from Toy CLI. Check installation, login and network using the toy skill") from None
    if r.returncode or data.get("code", 0):
        raise ValueError(data.get("message") or "Toy command failed. Verify the result of the original operation first")
    return data


def pages(*cmd):
    rows = []
    for n in range(1, 1001):
        res = toy(*cmd, "--page", n, "--size", 20)
        batch = res["list"] or []
        if n == 1:
            total = int(res["total"])
        if int(res["total"]) != total or (not batch and len(rows) < total):
            break
        rows.extend(batch)
        if len(rows) == total:
            return rows
        if len(rows) > total:
            break
    raise ValueError("Missing or changed page results. Fetch the list again")


def public_games(rows):
    result, ids, urls = [], set(), set()
    for row in rows:
        if (row.get("category") != "GAME" or row.get("status") != "published"
                or row.get("visibility") != "PUBLIC"
                or row.get("disposal_status", "NONE") != "NONE"):
            continue
        user = row["user_info"]
        url = row["url"]
        u = urlsplit(url)
        if (u.scheme != "https" or u.netloc not in ("www.bilibili.com", "bilibili.com")
                or not u.path.startswith("/toy/") or re.search(r"\s", url)
                or any(ord(c) < 32 for c in row["title"]) or not row["title"].strip()):
            raise ValueError("Invalid game name or link. Verify it on the publishing platform")
        if row["id"] in ids or url in urls:
            raise ValueError("Duplicate ID or link in list. Fetch again")
        ids.add(row["id"])
        urls.add(url)
        result.append(dict(id=row["id"], title=row["title"], url=url, mid=user["mid"],
                           author=user["name"], updated=row.get("mtime", 0),
                           app_only=bool(row.get("app_only_enabled"))))
    if len({g["mid"] for g in result}) > 1:
        raise ValueError("Multiple creators listed. Check the account first")
    return sorted(result, key=lambda g: (-g["updated"], g["id"]))


def norm(s):
    return re.sub(r"\s+", "", unicodedata.normalize("NFKC", s)).casefold()


def match(games, evidence):
    if not evidence:
        return None
    candidates = list(games)
    for item in evidence:
        key = norm(item)
        direct = [g for g in games if key == norm(g["title"]) or item.strip() == g["url"]]
        if not direct:
            titles = re.findall(r"《([^《》]+)》", item)
            if len(titles) != 1:
                return None
            direct = [g for g in games if norm(g["title"]) == norm(titles[0])]
        candidates = [g for g in candidates if g in direct]
    return candidates[0] if len(candidates) == 1 else None


def draft(games, game, args):
    name, link = game["title"], game["url"]
    cover = name if args.cover is None else args.cover.strip()
    fields = [args.hook, args.intro, args.challenge, *args.tag]
    if args.cover is not None and args.cover != name:
        fields.append(args.cover)
    if any(re.search(r"[\r\n]|联机|对战|组队|多人|[0-9二三四五六七八九十两]+人(?:同玩|协作|合作|开黑)|https?://", f) for f in fields):
        raise ValueError("Check selling points, tags and line breaks. The catalog provides game links")
    hook, intro = args.hook.strip(), args.intro.strip()
    if not hook or not intro or "【" in hook or f"《{name}》" in hook:
        raise ValueError("Supply only the gameplay hook. The prefix and game title are added automatically")
    title = f"【BilibiliToy】{hook}《{name}》"
    action = "Play in the Bilibili app 👇" if game["app_only"] else "Play now 👇"
    intro = f"{intro}\n\n《{name}》 {action}\n{link}"
    others = [f"【{g['title']}】 " + ("App only " if g["app_only"] else "") + g["url"]
              for g in games if g["id"] != game["id"]]
    if others:
        intro += "\n\nMy other games\n" + "\n".join(others)
    tags = [TOY_TAG]
    reserved = {"", TOY_TAG, norm(TOY_TOPIC)}
    for label in (name, *args.tag, "Gameplay"):
        label = label.strip()
        if norm(label.strip("#＃")) not in reserved and label not in tags:
            tags.append(label)
    pin = ("Open in the Bilibili app 👇" if game["app_only"] else "Play the game 👇") + "\n" + link
    if args.challenge.strip():
        pin += "\n\n" + args.challenge.strip()
    return dict(game=game, title=title, description=intro, category="Games", tags=tags,
                topic=TOY_TOPIC, topic_id=TOY_TOPIC_ID, cover_text=cover, pinned_draft=pin,
                lengths=dict(title=len(title), description=len(intro), tags=len(tags),
                             tag_slots=len(tags) + 1))


def link_video(game, args):
    bv = args.bvid
    if not re.fullmatch(r"BV[a-zA-Z0-9]{10}", bv):
        raise ValueError("Use the full BV ID from the submission receipt")

    def linked():
        return any(r["bvid"] == bv for r in toy("video", "list", game["id"])["list"] or [])

    if linked():
        return "already_bound"
    records = pages("video", "mine", "--keyword", game["title"])
    found = [r for r in records if r.get("bvid") == bv]
    if not found:
        return "not_listed"
    if (len(found) != 1 or found[0]["title"] != args.video_title
            or "《"+game["title"]+"》" not in args.video_title):
        raise ValueError("BV title mismatch. Check the original submission and target")
    if not args.apply:
        return "ready"
    toy("video", "bind", bv, "--toy", game["id"])
    return "bound" if linked() else "check_binding"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="action", required=True)
    m = sub.add_parser("match")
    m.add_argument("--evidence", action="append", default=[], help="one verified name or URL per option")
    d = sub.add_parser("draft")
    b = sub.add_parser("link")
    for p in (d, b):
        p.add_argument("--toy-id", type=int, required=True)
        p.add_argument("--mid", type=int, required=True)
        p.add_argument("--game", required=True)
    for key in ("hook", "intro"):
        d.add_argument("--"+key, required=True)
    d.add_argument("--cover", help='Use the full game title by default, a short title, or "" for a cover without text')
    d.add_argument("--tag", action="append", default=[], help="additional ordinary tag, repeatable")
    d.add_argument("--challenge", default="", help="optional question for the pinned comment draft")
    b.add_argument("--bvid", required=True)
    b.add_argument("--video-title", required=True)
    b.add_argument("--apply", action="store_true", help="bind only the checked BV and Toy")
    args = parser.parse_args()
    games = public_games(pages("mylist"))
    if args.action == "match":
        game = match(games, args.evidence)
        data = dict(state="matched" if game else "ask_title", target=game, games=games)
    else:
        found = [g for g in games if (g["id"], g["mid"], g["title"]) == (args.toy_id, args.mid, args.game)]
        if len(found) != 1:
            raise ValueError("The account, visibility or game title changed. Match the game again")
        game = found[0]
        if args.action == "draft":
            data = draft(games, game, args)
        else:
            data = dict(state=link_video(game, args), bvid=args.bvid, game=game)
    print(json.dumps(data, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError, TypeError, OSError, subprocess.TimeoutExpired) as exc:
        sys.exit(f"Incomplete. Check the current status first. {exc}")
