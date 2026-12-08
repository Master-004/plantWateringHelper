"""Build the HW 9 PDF (iPhone + iPad screenshots with labels). Run from the repo root after capture.sh."""
import subprocess
from pathlib import Path
ROOT = Path(__file__).resolve().parents[3]; D = Path(__file__).resolve().parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
S = [
 ("01-signin", "Sign in", "Google sign-in (Supabase Auth). Without keys, opens sample data."),
 ("02-house", "House", "Soil checks due, one-tap Water, swipe to postpone; room cards with mini shelves; + adds a plant or room."),
 ("03-room", "Room shelves", "Plants on oak shelves, sized by type; touch-and-hold to rearrange; Shelves/List switch."),
 ("04-plant", "Plant detail", "Status, Water / Postpone, details, link to its field guide, care history."),
 ("05-add", "Add plant", "Photo or icon, name, plant type, room, light, soil-check interval."),
 ("06-calendar", "Calendar", "Watered (blue) and upcoming soil checks (oak); days off shaded; day agenda."),
 ("07-learn", "Learn", "Daily lesson card, lesson library, Pests & problems, Botanical Field Guide."),
 ("08-guide", "Field Guide species", "Annotated botanical plate with numbered parts; Light, Watering, Plant health lessons."),
 ("09-health", "Plant health lesson", "Symptom plate with markers and cards: what you see, possible causes, what to check."),
 ("10-settings", "Settings", "Reminder time and day chips, rooms, plant requests, account."),
]
def fig(dev, key, title, desc, i):
    return f'<figure class="shot {dev}"><img src="shots/{dev}-{key}.png"><figcaption><b>{i}. {title}</b><br>{desc}</figcaption></figure>'
iphone = "".join(fig("iphone", k, t, d, i+1) for i, (k, t, d) in enumerate(S))
ipad_pages = ""
for p in range(0, len(S), 4):
    ipad_pages += '<section class="page"><h2>iPad (iPad Air 11-inch)</h2><div class="grid2">' + \
        "".join(fig("ipad", k, t, d, i+1) for i, (k, t, d) in list(enumerate(S))[p:p+4]) + "</div></section>"
html = f"""<!doctype html><html><head><meta charset="utf-8"><title>HW 9 — Plant Watering Helper</title><style>
@page {{ size: Letter; margin: 0.45in; }}
body {{ font-family: -apple-system, Helvetica, Arial, sans-serif; color:#1d1d1f; margin:0; font-size:9pt; }}
h1 {{ color:#3D6B4F; font-size:24pt; margin:0 0 4pt; }} h2 {{ color:#3D6B4F; font-size:14pt; margin:0 0 8pt; border-bottom:1.5px solid #DCEFE2; padding-bottom:3pt; }}
.page {{ page-break-before: always; }}
.grid5 {{ display:grid; grid-template-columns:repeat(5,1fr); gap:10pt 8pt; }}
.grid2 {{ display:grid; grid-template-columns:repeat(2,1fr); gap:10pt 14pt; }}
.shot {{ margin:0; text-align:center; page-break-inside:avoid; }}
.shot img {{ width:100%; border-radius:10pt; border:1px solid #d8d8dc; }}
.ipad img {{ max-height:3.85in; width:auto; max-width:100%; }}
figcaption {{ font-size:8pt; line-height:1.3; margin-top:3pt; color:#3a3a3c; }} figcaption b {{ color:#1d1d1f; }}
.intro {{ font-size:10pt; margin:2pt 0 10pt; color:#3a3a3c; }}
ul {{ margin:4pt 0 10pt 16pt; padding:0; font-size:9.5pt; }}
</style></head><body>
<h1>HW 9 — Plant Watering Helper: SwiftUI prototype</h1>
<p class="intro">Toby Alder · SwiftUI, iOS 17+ · runs on iPhone and iPad (universal target; iPad uses the top tab bar, 3-column room grid and 4–5 plants per shelf). Screens captured in offline demo mode with sample data.</p>
<ul><li><b>Navigation:</b> four tabs (House, Calendar, Learn, Settings) reaching every main area: rooms → shelves → plant detail; add/edit plant; calendar; lessons, field guide, plant health, pests; reminders, rooms and plant requests.</li>
<li><b>How to run:</b> open PlantWateringHelper.xcodeproj, pick any iPhone or iPad simulator, Run. Without Secrets.xcconfig the sign-in button opens sample data.</li></ul>
<h2>iPhone (iPhone 17)</h2><div class="grid5">{iphone}</div>
{ipad_pages}
</body></html>"""
(D / "hw9.html").write_text(html)
subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--no-pdf-header-footer",
                f"--print-to-pdf={D / 'HW9-PlantWateringHelper.pdf'}", str(D / "hw9.html")], check=True,
               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
print("wrote", D / "HW9-PlantWateringHelper.pdf")
