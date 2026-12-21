"""Write an offline review page next to the checked video, without embedding the video."""
import argparse
import hashlib
from html import escape
import json
from pathlib import Path
from urllib.parse import quote


# Each observed checkpoint is worth five points. Keep order in sync with quality.md.
RUBRIC = {
    "Opening": ("Clear focus", "Builds anticipation", "Timely payoff"),
    "Gameplay": ("Identifiable goal", "Clear action", "Understandable outcome"),
    "Selling point": ("Specific appeal", "Supported by gameplay"),
    "Storyboard": ("Spatial continuity", "Each segment serves a purpose"),
    "Visuals": ("Clear subject", "Motivated camera", "Stable details"),
    "Pacing": ("Time to decide", "Varied intensity"),
    "Sound": ("Synchronized feedback", "Distinct layers"),
    "Readability": ("Understandable muted on a small screen",),
    "Climax and ending": ("Delivers and leaves viewers curious",),
    "Technical quality and authenticity": ("Credible capture meets technical requirements",),
}
ROUNDS = ("Planning", "Rough cut", "Fine cut", "Final review")
# Accept keys from saved review notes without changing the English template.
LEGACY_SCORES = {
    "开场": "Opening", "玩法": "Gameplay", "卖点": "Selling point", "分镜": "Storyboard",
    "画面": "Visuals", "节奏": "Pacing", "声音": "Sound", "可读性": "Readability",
    "高潮与收尾": "Climax and ending", "技术与真实": "Technical quality and authenticity",
}
LEGACY_ROUNDS = {
    "策划": "Planning", "粗剪": "Rough cut", "精剪": "Fine cut", "终审": "Final review",
}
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


def review_keys(values, aliases):
    if not isinstance(values, dict):
        raise ValueError("Expected a mapping of review categories")
    result = {}
    for key, value in values.items():
        name = aliases.get(key, key)
        if name in result:
            raise ValueError(f"Duplicate review entry for {name}")
        result[name] = value
    return result


def quality_section(notes, check, button, tech_ok):
    q = notes.get("quality")
    if q is None:
        return "<h2>Creative review pending</h2><p>Missing evidence for individual criteria. Technical checks alone are insufficient.</p>"
    if q.get("sha256") and q["sha256"] != check["sha256"]:
        raise ValueError("These notes belong to another cut. Review this version")
    pending, failed = [], []
    if not q.get("sha256"):
        pending.append("Review record not verified for this version")
    if not tech_ok:
        failed.append("Technical checks failed")
    if not notes["title"].strip():
        pending.append("Title pending verification")
    elif check.get("title") and notes["title"] != check["title"]:
        failed.append("Title differs from video metadata")
    blockers = q.get("blockers")
    if blockers is None:
        pending.append("Disqualifiers not yet checked")
    elif not isinstance(blockers, list) or not all(isinstance(x, str) and x.strip() for x in blockers):
        raise ValueError("List unresolved issues in blockers. Use [] only after verifying there are none")
    else:
        failed.extend(blockers)

    scores = review_keys(q.get("scores", {}), LEGACY_SCORES)
    if scores.keys() - RUBRIC.keys():
        raise ValueError("Score categories do not match the rubric")
    total = 0
    rows = []
    for name, items in RUBRIC.items():
        frame, marks, evidence = scores.get(name, [None, "?" * len(items), ""])
        if (not isinstance(marks, str) or len(marks) != len(items)
                or set(marks) - set("01?") or not isinstance(evidence, str)):
            raise ValueError(f"{name} requires {len(items)} marks (1, 0 or ?) and written evidence")
        jump = button(frame) if frame is not None else ""
        known = frame is not None and bool(evidence.strip())
        if not known or "?" in marks:
            pending.append(name + " lacks a score or evidence")
        if (name in ("Gameplay", "Technical quality and authenticity") and "0" in marks) or (name == "Opening" and marks[0] == "0"):
            failed.append(name + " missed a required criterion")
        points = marks.count("1") * 5 if known else 0
        total += points
        symbols = {"1": "✓", "0": "×", "?": "?"}
        detail = " · ".join(symbols[m if known else "?"] + " " + item for m, item in zip(marks, items))
        result = str(points) if known and "?" not in marks else "Pending"
        rows.append(f'<article><b>{name} {result} / {5*len(items)}</b> {jump}'
                    f'<div>{detail}</div>{escape(evidence)}</article>')

    rounds = []
    observations = review_keys(q.get("rounds", {}), LEGACY_ROUNDS)
    for stage in ROUNDS:
        observation = observations.get(stage, "").strip()
        if not observation:
            pending.append(stage + " is missing")
        rounds.append(f"<li><b>{stage}</b> {escape(observation or 'Pending review')}</li>")
    flag_note = q.get("flags_review", "").strip() if check["review"] else "No flags"
    if not flag_note:
        pending.append("Technical flags need review")
    fixes = []
    for frame, issue, change, retest in q.get("fixes", []):
        if not all(t.strip() for t in (issue, change, retest)):
            pending.append("Incomplete revision log")
        fixes.append(f"<li>{button(frame)} {escape(issue)} → {escape(change)}"
                     f" · Retest: {escape(retest or 'Pending retest')}</li>")
    if failed:
        status = "Needs revision"
    elif pending:
        status = "Pending review"
    elif total >= 95:
        status = "Excellent"
    elif total >= 90:
        status = "Meets quality standards"
    elif total >= 85:
        status = "Needs polish"
    else:
        status = "Reselect shots or revise the structure"
    label = "Verified points" if pending else "Total"
    reasons = ", ".join(failed + pending)
    audience = q.get("audience", "").strip() or "No viewer testing"
    return (f'<h2>Creative quality · {status} · {label} {total} / 100</h2>'
            f'<p class="alert">{escape(reasons)}</p>'
            '<p>5 points each. ✓ Met × Missed ? Missing evidence. Click a timecode to replay. Scores come from the review notes.</p>'
            f'<div class="scores">{"".join(rows)}</div><h2>Four review rounds</h2><ul>{"".join(rounds)}</ul>'
            f'<p>Technical flags · {escape(flag_note or "Unrecorded")}</p>'
            f'<p>Viewer testing · {escape(audience)}</p>'
            + (f'<h2>Revisions and retests</h2><ul>{"".join(fixes)}</ul>' if fixes else ""))


def write_page(video, check, notes):
    with video.open("rb") as fh:
        if hashlib.file_digest(fh, "sha256").hexdigest() != check["sha256"]:
            raise ValueError("File and audit data differ. Run audit again")
    fps, frames = check["video"]["fps"], check["video"]["frames"]
    if not fps or not frames:
        raise ValueError("Missing frame rate or frame count")
    title = escape(notes["title"])
    checks = check["checks"]
    tech_ok = REQUIRED_CHECKS.issubset(checks) and all(v is True for v in checks.values())
    status = "Technical checks passed" if tech_ok else "Technical review needed"

    def button(frame, label=""):
        if type(frame) is not int or not 0 <= frame < frames:
            raise ValueError(f"Frame number out of range: {frame}")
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
    out = video.with_name("review.html")
    content = f"""<!doctype html>
<html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{title} · Gameplay review</title>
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
</style><main><header>Gameplay review · <a href="{link}">Open MP4 ↗</a></header>
<h1>{title}</h1>
<video id="player" src="{link}" controls playsinline preload="auto"></video>
<nav><button id="prev">Previous frame</button><button id="next">Next frame</button><button id="back">Back 2 seconds</button><output id="stamp"></output></nav>
<nav aria-label="Review segments"><button data-stop="3">Opening 3 seconds</button><button data-stop="10" data-silent>First 10 seconds muted</button><button data-stop="20">Gameplay in the first 20 seconds</button><button id="tail">Last 5 seconds</button><button id="small" aria-pressed="false">Small screen</button></nav>
<section>{"".join(buttons)}</section>
<h2>{status}</h2>
<p>{data["width"]} × {data["height"]} · {fps:g} fps · {frames} frames · {check["seconds"]:.3f} s · {float(check["LUFS"]):.2f} LUFS · {float(check["dBTP"]):.2f} dBTP</p>
{quality}
<h2>Review notes</h2><ul>{findings}</ul>
<details><summary>Technical flags ({len(flags)})</summary><ul>{alerts}</ul></details>
<p id="warning"></p></main>
<script>
const el = id => document.getElementById(id), v=el("player"), rate={fps}, total={frames}
const current = () => Math.min(total-1,Math.floor(v.currentTime*rate+0.0001))
let stopAt = null, mutedBefore = false, tick
function playClip() {{
  v.play().catch(error=>{{
    if(error.name==="AbortError") return
    resetClip()
    el("warning").textContent="Autoplay failed. Use the player controls to review manually."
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
  el("small").textContent=small?"Restore width":"Small screen"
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
v.onerror=()=>el("warning").textContent="Keep this page with the original MP4 in the same folder. Use a browser that supports local video."
time()
</script></html>"""
    with out.open("x", encoding="utf-8") as f:
        f.write(content)
    return out


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--template", type=Path, metavar="AUDIT", help="Generate a review JSON template for this audit")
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
        parser.error("Supply video audit notes or use --template AUDIT")
