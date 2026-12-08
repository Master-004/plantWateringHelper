"""Build the HW 8 submission PDF from the project docs.

Usage (from the repo root):
    python3 docs/course/homework-8-spec-storyboard/build_hw8.py
Writes docs/course/homework-8-spec-storyboard/hw8.html, then prints it to docs/course/homework-8-spec-storyboard/HW8-PlantWateringHelper.pdf with headless Chrome.
"""
import html, re, subprocess, sys
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
OUT_DIR = Path(__file__).resolve().parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

# ---------- tiny Markdown → HTML (enough for our docs) ----------
def inline(text):
    text = html.escape(text, quote=False)
    text = re.sub(r"`([^`]+)`", r"<code>\1</code>", text)
    text = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", text)
    text = re.sub(r"(?<![\w*])\*([^*\n]+)\*(?!\w)", r"<em>\1</em>", text)
    text = re.sub(r"(?<![\w])_([^_\n]+)_(?![\w])", r"<em>\1</em>", text)
    text = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"<span class='ref'>\1</span>", text)
    return text

def md(src, shift=0):
    lines = src.splitlines()
    out, i = [], 0
    while i < len(lines):
        line = lines[i]
        if line.startswith("```"):
            j = i + 1
            while j < len(lines) and not lines[j].startswith("```"):
                j += 1
            out.append("<pre>" + html.escape("\n".join(lines[i + 1:j])) + "</pre>")
            i = j + 1
            continue
        m = re.match(r"^(#{1,6})\s+(.*)", line)
        if m:
            level = min(len(m.group(1)) + shift, 6)
            out.append(f"<h{level}>{inline(m.group(2))}</h{level}>")
            i += 1
            continue
        if re.match(r"^\s*---+\s*$", line):
            out.append("<hr>")
            i += 1
            continue
        if line.startswith(">"):
            block = []
            while i < len(lines) and lines[i].startswith(">"):
                block.append(re.sub(r"^>\s?", "", lines[i]))
                i += 1
            out.append("<blockquote>" + md("\n".join(block), shift) + "</blockquote>")
            continue
        if line.startswith("|"):
            rows = []
            while i < len(lines) and lines[i].startswith("|"):
                rows.append(lines[i])
                i += 1
            cells = [[c.strip() for c in r.strip().strip("|").split("|")] for r in rows]
            head, body = cells[0], [r for r in cells[1:] if not all(re.match(r"^:?-+:?$", c) for c in r)]
            t = "<table><thead><tr>" + "".join(f"<th>{inline(c)}</th>" for c in head) + "</tr></thead><tbody>"
            for r in body:
                t += "<tr>" + "".join(f"<td>{inline(c)}</td>" for c in r) + "</tr>"
            out.append(t + "</tbody></table>")
            continue
        if re.match(r"^\s*[-*]\s+", line):
            items = []
            while i < len(lines) and re.match(r"^\s*[-*]\s+", lines[i]):
                items.append(re.sub(r"^\s*[-*]\s+", "", lines[i]))
                i += 1
            out.append("<ul>" + "".join(f"<li>{inline(x)}</li>" for x in items) + "</ul>")
            continue
        if re.match(r"^\s*\d+\.\s+", line):
            start = int(re.match(r"^\s*(\d+)", line).group(1))
            items = []
            while i < len(lines) and re.match(r"^\s*\d+\.\s+", lines[i]):
                items.append(re.sub(r"^\s*\d+\.\s+", "", lines[i]))
                i += 1
            out.append(f"<ol start='{start}'>" + "".join(f"<li>{inline(x)}</li>" for x in items) + "</ol>")
            continue
        if not line.strip():
            i += 1
            continue
        para = [line]
        i += 1
        while i < len(lines) and lines[i].strip() and not re.match(r"^(#|>|\||```|\s*[-*]\s|\s*\d+\.\s|---)", lines[i]):
            para.append(lines[i])
            i += 1
        out.append("<p>" + inline(" ".join(para)) + "</p>")
    return "\n".join(out)

def read(rel):
    return (ROOT / rel).read_text()

def drop_title(src):
    """Remove the first H1 so the section heading we add isn't duplicated."""
    return re.sub(r"^# .*\n", "", src, count=1)

def img(rel):
    return os.path.relpath(ROOT / rel, OUT_DIR)  # relative, so the HTML works from any checkout

# ---------- sections ----------
shots = [
    ("01-sign-in", "Sign in", "Google sign-in (mocked in the shell)"),
    ("02-house", "House", "Needs Water strip with one-tap Water (plays a watering-can pour), Room tiles, + button"),
    ("03-room", "Room", "A room's plants, soonest due first"),
    ("04-plant-detail", "Plant detail", "Due date, Water / Postpone, Care History"),
    ("05-postpone", "Postpone sheet", "Push the due date 1–14 days from today"),
    ("06-add-plant", "Add Plant", "Plant Icon picker, Room, Light Need, interval, Last watered"),
    ("07-calendar", "Calendar", "Past Waterings, projected due dates, Off Days"),
    ("08-learn", "Learn", "Built-in Care Tips"),
    ("09-settings", "Settings", "Per-weekday reminder times, Rooms, sign out"),
]
shot_grid = "".join(
    f"<figure class='shot'><img src='{img(f'docs/course/homework-8-spec-storyboard/shell-screenshots/{n}.png')}'><figcaption><b>{t}</b><br>{c}</figcaption></figure>"
    for n, t, c in shots
)

tree = """PlantWateringHelper/
├── PlantWateringHelper.xcodeproj
├── PlantWateringHelper/
│   ├── App/            PlantWateringHelperApp.swift (TabView shell), DemoLaunch.swift
│   ├── Model/          Models.swift, CareSchedule.swift (Due Date rules), Tip.swift
│   ├── Store/          PlantStore.swift (@Observable, in-memory), MockData.swift
│   ├── Views/
│   │   ├── House/      HouseView, NeedsWaterRow, RoomTile, RoomView
│   │   ├── Plant/      PlantDetailView, PlantFormView, WateringSheet, PostponeSheet
│   │   ├── Calendar/   CareCalendarView
│   │   ├── Learn/      LearnView, TipDetailView
│   │   ├── Settings/   SettingsView, ReminderDayRow, RoomsView
│   │   └── Shared/     Components, SignInView
│   ├── Resources/      Tips.json
│   └── Assets.xcassets
├── GLOSSARY.md
└── docs/  SPEC.md · PROCESS.md · adr/ · diagrams/ · storyboard/ · shell/"""

adrs = "".join(
    "<div class='adr'>" + md(p.read_text(), shift=2) + "</div>"
    for p in sorted((ROOT / "docs" / "2-design" / "adr").glob("*.md"))
)

data_notes = drop_title(read("docs/2-design/diagrams/data-model.md"))
data_notes = data_notes.split("## Regenerate")[0]
data_notes = re.sub(r"!\[.*?\]\(.*?\)\n", "", data_notes)

doc = f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>HW 8 — Plant Watering Helper</title>
<style>
@page {{ size: Letter; margin: 0.6in 0.65in; }}
* {{ box-sizing: border-box; }}
body {{ font-family: -apple-system, "Helvetica Neue", Helvetica, Arial, sans-serif; color: #1d1d1f; font-size: 10pt; line-height: 1.42; margin: 0; }}
h1 {{ font-size: 22pt; color: #3D6B4F; margin: 0 0 6pt; letter-spacing: -0.3px; }}
h2 {{ font-size: 15pt; color: #3D6B4F; margin: 16pt 0 6pt; border-bottom: 1.5px solid #DCEFE2; padding-bottom: 3pt; }}
h3 {{ font-size: 12pt; margin: 12pt 0 4pt; }}
h2, h3, h4 {{ break-after: avoid; page-break-after: avoid; }}
h4, h5, h6 {{ font-size: 10.5pt; margin: 10pt 0 3pt; }}
p {{ margin: 4pt 0 6pt; }}
code {{ font-family: Menlo, monospace; font-size: 8.8pt; background: #F2F4F2; padding: 0 3px; border-radius: 3px; }}
pre {{ font-family: Menlo, monospace; font-size: 8.3pt; background: #F6F8F6; border: 1px solid #E3E8E4; border-radius: 6px; padding: 8pt 10pt; white-space: pre-wrap; page-break-inside: avoid; }}
table {{ border-collapse: collapse; width: 100%; margin: 6pt 0 10pt; font-size: 9.2pt; page-break-inside: auto; }}
tr {{ page-break-inside: avoid; }}
th {{ background: #DCEFE2; text-align: left; padding: 4pt 6pt; border: 1px solid #C9DCCF; }}
td {{ padding: 4pt 6pt; border: 1px solid #E1E6E2; vertical-align: top; }}
blockquote {{ margin: 6pt 0; padding: 6pt 12pt; background: #FFFBEA; border-left: 3px solid #C9B458; border-radius: 4px; }}
ul, ol {{ margin: 4pt 0 6pt 16pt; padding: 0; }} li {{ margin: 2pt 0; }}
hr {{ border: 0; border-top: 1px solid #E3E3E8; margin: 10pt 0; }}
.ref {{ color: #3D6B4F; }}
.section {{ page-break-before: always; }}
.kicker {{ color: #6e6e73; font-size: 10pt; text-transform: uppercase; letter-spacing: .6px; margin-bottom: 2pt; }}
.cover {{ display: flex; flex-direction: column; height: 9.6in; }}
.cover h1 {{ font-size: 32pt; margin-top: 0.6in; }}
.cover .author {{ font-size: 12pt; font-weight: 600; color: #1d1d1f; margin: 2pt 0 10pt; }}
.cover .sub {{ font-size: 13pt; color: #3a3a3c; }}
.cover .hero {{ display: flex; gap: 14pt; margin: 22pt 0; }}
.cover .hero img {{ width: 31%; border-radius: 14pt; border: 1px solid #ddd; }}
.toc {{ font-size: 11pt; }} .toc li {{ margin: 4pt 0; }}
.full {{ width: 100%; display: block; margin: 6pt auto; }}
.storyboard {{ height: 8.15in; width: auto; display: block; margin: 0 auto; }}
.grid {{ display: grid; grid-template-columns: repeat(5, 1fr); gap: 6pt 10pt; margin-top: 6pt; }}
.shot {{ margin: 0; text-align: center; page-break-inside: avoid; }}
.shot img {{ width: 88%; border-radius: 12pt; border: 1px solid #d8d8dc; }}
.shot figcaption {{ font-size: 8.5pt; color: #3a3a3c; margin-top: 3pt; line-height: 1.3; }}
.adr {{ border: 1px solid #E1E6E2; border-radius: 6px; padding: 2pt 10pt 6pt; margin: 8pt 0; page-break-inside: avoid; }}
.note {{ background: #F3FAF5; border: 1px solid #DCEFE2; border-radius: 6px; padding: 8pt 10pt; margin: 8pt 0; }}
</style></head><body>

<div class="cover">
  <div class="kicker">HW 8 · Project 2 kickoff · Option 2 (own app)</div>
  <h1>Plant Watering Helper</h1>
  <div class="author">Toby Alder · November 2026</div>
  <div class="sub">A SwiftUI app on hosted Supabase that tells one person when each indoor plant needs water, on a schedule that fits their week.</div>
  <div class="hero">
    <img src="{img('docs/course/homework-8-spec-storyboard/shell-screenshots/02-house.png')}"><img src="{img('docs/course/homework-8-spec-storyboard/shell-screenshots/04-plant-detail.png')}"><img src="{img('docs/course/homework-8-spec-storyboard/shell-screenshots/07-calendar.png')}">
  </div>
  <h3>Contents</h3>
  <ol class="toc">
    <li>Agentic AI IDE setup</li>
    <li>Storyboard</li>
    <li>Spec: grilling process (before → after), the spec, glossary, and decision records</li>
    <li>Data design</li>
    <li>UI started in SwiftUI</li>
  </ol>
</div>

<div class="section">
  <div class="kicker">Part 1</div>
  <h1>Agentic AI IDE setup</h1>
  <p>This project is built with <b>Claude Code</b>, an agentic AI coding tool, running in the Claude desktop app on macOS. It sits beside Xcode 27 and works directly in the project folder: it reads and writes files, runs shell commands such as <code>xcodebuild</code> and <code>xcrun simctl</code>, and loads reusable <i>skills</i>.</p>
  <h3>How it was used for HW 8</h3>
  <ul>
    <li><b>Spec work:</b> ran the <code>grill-with-docs</code> workflow (the <i>grilling</i> and <i>domain-modeling</i> skills) for five question rounds, then wrote the implementation spec, glossary, and ADRs (Part 3).</li>
    <li><b>Diagrams:</b> generated the ERD (Part 4) and the storyboard (Part 2) from the spec, rendered locally to PNG.</li>
    <li><b>Code:</b> created the Xcode project and SwiftUI shell, built it with <code>xcodebuild</code>, ran it on the iOS Simulator, and captured the screenshots in Part 5.</li>
  </ul>
  <h3>Project layout</h3>
  <pre>{html.escape(tree)}</pre>
</div>

<div class="section">
  <div class="kicker">Part 2</div>
  <h1>Storyboard</h1>
  <p>Twelve frames across three flows: <b>Getting started</b>, <b>Daily care</b>, and <b>Plan, learn, organize</b>. Together they cover all nine screens in the spec. Solid arrows are user actions; dashed arrows are tab switches.</p>
  <img class="storyboard" src="{img('docs/1-planning/storyboard/storyboard.png')}">
</div>

<div class="section">
  <div class="kicker">Part 3 · Spec</div>
  {md(read('docs/1-planning/PROCESS.md'))}
</div>

<div class="section">
  <div class="kicker">Part 3 · Spec</div>
  {md(read('docs/2-design/SPEC.md'))}
</div>

<div class="section">
  <div class="kicker">Part 3 · Spec — appendix</div>
  {md(read('GLOSSARY.md').replace('# Plant Watering Helper', '# Glossary', 1))}
  <h2>Architecture decision records</h2>
  {adrs}
</div>

<div class="section">
  <div class="kicker">Part 4</div>
  <h1>Data design</h1>
  <img class="full" src="{img('docs/2-design/diagrams/data-model.png')}" style="max-height:5.6in;width:auto">
  {md(data_notes)}
</div>

<div class="section">
  <div class="kicker">Part 5</div>
  <h1>UI started in SwiftUI</h1>
  <p>A working navigation shell: a <code>TabView</code> with <b>House · Calendar · Learn · Settings</b> and every screen from the storyboard. It runs on an in-memory <code>@Observable</code> store with sample data, so watering, postponing, editing waterings, adding, editing, and deleting plants, and room CRUD all work today. The Due Date rules (SPEC §6.1) are real code in <code>CareSchedule.swift</code>. Each plant shows one of 24 built-in illustrations (its <b>Plant Icon</b>), and tapping <b>Water</b> plays a short watering-can pour over the plant before the Watering is logged. Milestone 2 replaces the store's arrays with Supabase queries and adds Google sign-in. The views don't change.</p>
  <div class="grid">{shot_grid}</div>
  <p class="note">Screenshots: iPhone 16 Pro simulator (iOS 18.2), built with Xcode 27.1. Deployment target iOS 17. Run from Xcode with the <i>PlantWateringHelper</i> scheme.</p>
</div>

</body></html>"""

OUT_DIR.mkdir(parents=True, exist_ok=True)
html_path = OUT_DIR / "hw8.html"
pdf_path = OUT_DIR / "HW8-PlantWateringHelper.pdf"
html_path.write_text(doc)
subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--no-pdf-header-footer",
                "--allow-file-access-from-files", f"--print-to-pdf={pdf_path}", html_path.as_uri()],
               check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
print(pdf_path)
