"""Match a public game, assemble submission fields or resume a *known* BV. No uploads."""
import argparse
import json
import re
import subprocess
import sys
import unicodedata
from urllib.parse import urlsplit


def toy(*args):
    cmd = ["toy", *map(str, args), "--json"]
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=40)
    try:
        data = json.loads(r.stdout)
    except ValueError:
        raise ValueError("Toy CLI 无有效 JSON，请按 toy 技能检查安装、登录态及网络") from None
    if r.returncode or data.get("code", 0):
        raise ValueError(data.get("message") or "Toy 命令执行失败，先核查原操作的结果")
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
    raise ValueError("分页结果缺失或查询期间发生变化，请重新拉取")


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
            raise ValueError("游戏名称或链接异常，请回发布平台核实")
        if row["id"] in ids or url in urls:
            raise ValueError("列表中出现重复 ID 或链接，需重新查询")
        ids.add(row["id"])
        urls.add(url)
        result.append(dict(id=row["id"], title=row["title"], url=url, mid=user["mid"],
                           author=user["name"], updated=row.get("mtime", 0),
                           app_only=bool(row.get("app_only_enabled"))))
    if len({g["mid"] for g in result}) > 1:
        raise ValueError("列表包含多个作者，先核对账号")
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
        raise ValueError("检查卖点、标签及换行，游戏链接由清单提供")
    hook, intro = args.hook.strip(), args.intro.strip()
    if not hook or not intro or "【" in hook or f"《{name}》" in hook:
        raise ValueError("只提供玩法句，前缀和游戏名自动添加")
    title = f"【BilibiliToy】{hook}《{name}》"
    action = "在 B 站 App 里玩👇" if game["app_only"] else "点击即玩👇"
    intro = f"{intro}\n\n《{name}》{action}\n{link}"
    others = [f"【{g['title']}】" + ("仅 App " if g["app_only"] else "") + g["url"]
              for g in games if g["id"] != game["id"]]
    if others:
        intro += "\n\n我的其他游戏：\n" + "\n".join(others)
    tags = list(dict.fromkeys(["BilibiliToy", name, *args.tag, "实机演示"]))
    pin = ("B 站 App 入口👇" if game["app_only"] else "游戏入口👇") + "\n" + link
    if args.challenge.strip():
        pin += "\n\n" + args.challenge.strip()
    return dict(game=game, title=title, description=intro, category="游戏", tags=tags,
                cover_text=cover, pinned_draft=pin,
                lengths=dict(title=len(title), description=len(intro), tags=len(tags)))


def link_video(game, args):
    bv = args.bvid
    if not re.fullmatch(r"BV[a-zA-Z0-9]{10}", bv):
        raise ValueError("使用投稿回执中的完整 BV 号")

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
        raise ValueError("BV 对应的标题与记录不一致，请核对原稿和目标")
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
    d.add_argument("--cover", help='封面默认写游戏全名，可指定简称，传入空字符串 "" 表示无字封面')
    d.add_argument("--tag", action="append", default=[])
    d.add_argument("--challenge", default="")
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
            raise ValueError("当前账号、公开状态或游戏名发生变化，请重新匹配")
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
        sys.exit(f"未完成，先核实当前状态。{exc}")
