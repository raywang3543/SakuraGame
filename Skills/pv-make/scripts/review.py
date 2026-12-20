"""Write an offline review page next to the checked video, without embedding the video."""
import argparse
import hashlib
from html import escape
import json
from pathlib import Path
from urllib.parse import quote


# Each observed checkpoint is worth five points. Keep order in sync with quality.md.
RUBRIC = {
    "开场": ("焦点明确", "产生期待", "及时兑现"),
    "玩法": ("目标可辨", "动作清楚", "结果有因"),
    "卖点": ("乐趣具体", "有实机证据"),
    "分镜": ("空间连续", "每段有用"),
    "画面": ("主体清晰", "运镜有据", "细节稳定"),
    "节奏": ("有判断时间", "有强弱变化"),
    "声音": ("反馈同步", "层次清楚"),
    "可读性": ("小屏静音可懂",),
    "高潮与收尾": ("兑现并留下期待",),
    "技术与真实": ("实录可信且技术达标",),
}
ROUNDS = ("策划", "粗剪", "精剪", "终审")
REQUIRED_CHECKS = {"cadence", "resolution", "frames", "duration", "sync_length",
                   "video", "audio", "loudness"}


def template(check):
    return {
        "title": check.get("title", ""), "chapters": [], "review": [],
        "quality": {
            "sha256": check["sha256"],
            "scores": {k: [None, "?" * len(v), ""] for k, v in RUBRIC.items()},
            "rounds": dict.fromkeys(ROUNDS, ""), "blockers": None,
            "flags_review": "", "audience": "", "fixes": [],
        },
    }


def quality_section(notes, check, button, tech_ok):
    q = notes.get("quality")
    if q is None:
        return "<h2>创作质量待复核</h2><p>未附分项证据，技术检查不代替审片。</p>"
    if q.get("sha256") and q["sha256"] != check["sha256"]:
        raise ValueError("审片记录来自另一版视频，请复核本版")
    pending, failed = [], []
    if not q.get("sha256"):
        pending.append("未核对本版记录")
    if not tech_ok:
        failed.append("技术检查未通过")
    if not notes["title"].strip():
        pending.append("片名待核")
    elif check.get("title") and notes["title"] != check["title"]:
        failed.append("片名与视频元数据不一致")
    blockers = q.get("blockers")
    if blockers is None:
        pending.append("尚未核对否决项")
    elif not isinstance(blockers, list) or not all(isinstance(x, str) and x.strip() for x in blockers):
        raise ValueError("blockers 应列出未解决的问题，核清且无问题时填 []")
    else:
        failed.extend(blockers)

    scores = q.get("scores", {})
    if not isinstance(scores, dict) or scores.keys() - RUBRIC.keys():
        raise ValueError("分项名称与评分表不匹配")
    total = 0
    rows = []
    for name, items in RUBRIC.items():
        frame, marks, evidence = scores.get(name, [None, "?" * len(items), ""])
        if (not isinstance(marks, str) or len(marks) != len(items)
                or set(marks) - set("01?") or not isinstance(evidence, str)):
            raise ValueError(f"{name} 需要 {len(items)} 个 1、0 或 ? 和文字证据")
        jump = button(frame) if frame is not None else ""
        known = frame is not None and bool(evidence.strip())
        if not known or "?" in marks:
            pending.append(name + "缺评分或证据")
        if (name in ("玩法", "技术与真实") and "0" in marks) or (name == "开场" and marks[0] == "0"):
            failed.append(name + "的必要条件未达标")
        points = marks.count("1") * 5 if known else 0
        total += points
        symbols = {"1": "✓", "0": "×", "?": "?"}
        detail = "　".join(symbols[m if known else "?"] + item for m, item in zip(marks, items))
        result = str(points) if known and "?" not in marks else "待核"
        rows.append(f'<article><b>{name}　{result} / {5*len(items)}</b>　{jump}'
                    f'<div>{detail}</div>{escape(evidence)}</article>')

    rounds = []
    for stage in ROUNDS:
        observation = q.get("rounds", {}).get(stage, "").strip()
        if not observation:
            pending.append(stage + "未记")
        rounds.append(f"<li><b>{stage}</b>　{escape(observation or '待复核')}</li>")
    flag_note = q.get("flags_review", "").strip() if check["review"] else "无提示"
    if not flag_note:
        pending.append("技术提示待回看")
    fixes = []
    for frame, issue, change, retest in q.get("fixes", []):
        if not all(t.strip() for t in (issue, change, retest)):
            pending.append("返修记录不全")
        fixes.append(f"<li>{button(frame)} {escape(issue)} → {escape(change)}"
                     f"　复测　{escape(retest or '待复测')}</li>")
    if failed:
        status = "退修"
    elif pending:
        status = "待复核"
    elif total >= 95:
        status = "优秀"
    elif total >= 90:
        status = "达到质量标准"
    elif total >= 85:
        status = "继续打磨"
    else:
        status = "重新选镜或调整结构"
    label = "已核得分" if pending else "总分"
    reasons = "、".join(failed + pending)
    audience = q.get("audience", "").strip() or "未做真人测试"
    return (f'<h2>创作质量 · {status}　{label} {total} / 100</h2>'
            f'<p class="alert">{escape(reasons)}</p>'
            '<p>每项 5 分。✓ 达到　× 未达到　? 缺证据。点时间码回看，分项来自审片记录。</p>'
            f'<div class="scores">{"".join(rows)}</div><h2>四轮复核</h2><ul>{"".join(rounds)}</ul>'
            f'<p>技术提示复核　{escape(flag_note or "未记录")}</p>'
            f'<p>观众测试　{escape(audience)}</p>'
            + (f'<h2>返修与复测</h2><ul>{"".join(fixes)}</ul>' if fixes else ""))


def write_page(video, check, notes):
    with video.open("rb") as fh:
        if hashlib.file_digest(fh, "sha256").hexdigest() != check["sha256"]:
            raise ValueError("文件与验收数据不匹配，请重新执行 audit")
    fps, frames = check["video"]["fps"], check["video"]["frames"]
    if not fps or not frames:
        raise ValueError("缺少帧率或帧数")
    title = escape(notes["title"])
    checks = check["checks"]
    tech_ok = REQUIRED_CHECKS.issubset(checks) and all(v is True for v in checks.values())
    status = "技术检查通过" if tech_ok else "有技术项需复核"

    def button(frame, label=""):
        if type(frame) is not int or not 0 <= frame < frames:
            raise ValueError(f"成片帧号超出范围 {frame}")
        sec, fr = divmod(frame, round(fps))
        return f'<button data-frame="{frame}"><b>{sec//60:02}:{sec%60:02}:{fr:02}</b> {escape(label)}</button>'

    buttons = [button(frame, label) for frame, label in notes.get('chapters', [])]
    quality = quality_section(notes, check, button, tech_ok)
    findings = "".join(f"<li>{escape(note)}</li>" for note in notes["review"])
    flags = sorted(REQUIRED_CHECKS - checks.keys())
    flags.extend(k for k, result in checks.items() if result is not True)
    flags.extend(check["review"])
    alerts = "".join(f"<li>{escape(event)}</li>" for event in flags)
    link = quote(video.name)
    data = check["video"]
    out = video.with_name("审片与验收.html")
    content = f"""<!doctype html>
<html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{title} · 实机审片</title>
<style>
*{{box-sizing:border-box}}body{{margin:auto;max-width:1080px;padding:2vw 4vw 6vh;background:#101b22;color:#eef4f5;font:16px/1.7 system-ui}}
h1{{font-size:clamp(21px,4vw,32px);margin:.4em 0}}h2{{font-size:18px;margin-top:1.4em}}
video{{display:block;width:100%;max-height:62vh;background:black}}
button{{font:inherit;padding:.35em .7em;margin:3px;border:1px solid #385360;border-radius:5px;background:#1c303b;color:inherit;cursor:pointer}}
button:hover,button:focus{{border-color:#78e1ce}}a,b,output{{color:#80e5d0}}b,output{{font:15px monospace}}output{{padding:0 10px}}
p,li{{color:#bdcdd2}}ul{{padding-left:1.25em}}nav{{display:flex;align-items:center;flex-wrap:wrap;margin:.8em 0}}details{{overflow-wrap:anywhere}}
.scores{{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,355px),1fr));gap:10px}}
article{{background:#162932;padding:14px;border-radius:6px}}article div{{color:#bdcdd2;font-size:.93em}}
.alert{{color:#ffbd93}}main{{overflow-wrap:anywhere}}video.small{{display:block;max-width:min(100%,360px);margin:auto}}
@media(max-width:500px){{body{{font-size:14px}}button{{margin:2px;padding:.4em .6em}}}}
</style><main><header>实机审片 · <a href="{link}">打开 MP4 ↗</a></header>
<h1>{title}</h1>
<video id="player" src="{link}" controls playsinline preload="auto"></video>
<nav><button id="prev">上一帧</button><button id="next">下一帧</button><button id="back">回看 2 秒</button><output id="stamp"></output></nav>
<nav aria-label="分段检查"><button data-stop="3">开场 3 秒</button><button data-stop="10" data-silent>静音看前 10 秒</button><button data-stop="20">前 20 秒看玩法</button><button id="tail">最后 5 秒</button><button id="small" aria-pressed="false">小屏预览</button></nav>
<section>{"".join(buttons)}</section>
<h2>{status}</h2>
<p>{data["width"]} × {data["height"]}　{fps:g} fps　{frames} 帧　{check["seconds"]:.3f} 秒　{float(check["LUFS"]):.2f} LUFS　{float(check["dBTP"]):.2f} dBTP</p>
{quality}
<h2>审片备注</h2><ul>{findings}</ul>
<details><summary>技术复核点（{len(flags)}）</summary><ul>{alerts}</ul></details>
<p id="warning"></p></main>
<script>
const el = id => document.getElementById(id), v=el("player"), rate={fps}, total={frames}
const current = () => Math.min(total-1,Math.floor(v.currentTime*rate+0.0001))
let stopAt = null, mutedBefore = false, tick
function playClip() {{
  v.play().catch(error=>{{
    if(error.name==="AbortError") return
    resetClip()
    el("warning").textContent="未能自动播放，请用播放器手动复查。"
  }})
}}
function resetClip() {{
  if (stopAt !== null) v.muted = mutedBefore
  stopAt = null
}}
function jump(frame) {{
  resetClip()
  v.pause()
  v.currentTime=(Math.max(0,Math.min(total-1,frame))+0.15)/rate
  time()
}}
function time() {{
  const n=current(), sec=Math.floor(n/rate)
  el("stamp").value=[Math.floor(sec/60),sec%60,n%Math.round(rate)].map(x=>String(x).padStart(2,"0")).join(":")+" · "+n
}}
el("prev").onclick=()=>jump(current()-1)
el("next").onclick=()=>jump(current()+1)
el("back").onclick=()=>{{jump(current()-Math.round(2*rate));playClip()}}
document.querySelectorAll("[data-frame]").forEach(b=>b.onclick=()=>{{
  jump(+b.dataset.frame)
  if(v.getBoundingClientRect().top<0) v.scrollIntoView({{block:"center"}})
}})
document.querySelectorAll("[data-stop]").forEach(b=>b.onclick=()=>{{
  resetClip()
  mutedBefore = v.muted
  stopAt = Math.min(+b.dataset.stop,total/rate)
  if (b.hasAttribute("data-silent")) v.muted=true
  v.currentTime=0
  playClip()
}})
el("tail").onclick=()=>{{jump(total-Math.round(5*rate));playClip()}}
el("small").onclick=()=>{{
  const small=v.classList.toggle("small")
  el("small").setAttribute("aria-pressed",String(small))
  el("small").textContent=small?"恢复原宽":"小屏预览"
}}
function monitor() {{
  time()
  if(stopAt!==null && v.currentTime>=stopAt) {{v.pause();resetClip()}}
  if(!v.paused) tick=requestAnimationFrame(monitor)
}}
v.onplay=()=>{{cancelAnimationFrame(tick);monitor()}}
v.onpause=()=>{{if(v.paused)resetClip()}}
v.onended=resetClip
v.ontimeupdate=time
v.onloadedmetadata=time
v.onerror=()=>el("warning").textContent="请将本页与原名 MP4 放在同一目录，用支持本地视频的浏览器打开。"
time()
</script></html>"""
    with out.open("x", encoding="utf-8") as f:
        f.write(content)
    return out


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--template", type=Path, metavar="AUDIT", help="根据本次技术检查输出待填的审片 JSON")
    for name in ("video", "audit", "notes"):
        parser.add_argument(name, type=Path, nargs="?")
    a = parser.parse_args()
    if a.template and not a.video:
        print(json.dumps(template(json.loads(a.template.read_text(encoding="utf-8"))),
                         ensure_ascii=False, indent=2))
    elif a.video and a.audit and a.notes and not a.template:
        print(write_page(a.video, json.loads(a.audit.read_text(encoding="utf-8")),
                         json.loads(a.notes.read_text(encoding="utf-8"))))
    else:
        parser.error("请提供 video audit notes，或使用 --template AUDIT")
