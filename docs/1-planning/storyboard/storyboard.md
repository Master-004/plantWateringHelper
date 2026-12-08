# Storyboard

![Plant Watering Helper — Storyboard](storyboard.png)

Twelve frames across three user flows. Together they cover all nine screens in [SPEC §7](../../2-design/SPEC.md#7-screens).

| Flow | Frames | What it shows |
|---|---|---|
| 1 — Getting started | Sign in → House (empty) → Add Plant → Plant detail | First launch; backdating **Last watered** so an existing plant isn't due immediately |
| 2 — Daily care | Reminder → House (Needs Water) → Postpone sheet → Room | The main job: one-tap Water, swipe to Postpone, browse by Room |
| 3 — Plan, learn, organize | Calendar → Learn → Settings → Rooms | Projected due dates and Off Days, Care Tips, weekday reminder times, Room CRUD |

Solid arrows are user actions; dashed arrows are tab switches. All data is mock data (today = Wed Nov 11, 2026, with Wednesday as an Off Day).

## Regenerate

```bash
"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new --hide-scrollbars \
  --force-device-scale-factor=2 --window-size=1440,2400 \
  --screenshot="$PWD/storyboard.png" "file://$PWD/storyboard.html"
```
