import sys
from xml.sax.saxutils import escape as e
out = sys.argv[1]
W, H = 1000, 1240
HDR, ROW, PAD = 34, 23, 10
C = {
 'table': ('#3D6B4F', '#DCEFE2'),
 'auth':  ('#4A6A9B', '#DDE6F5'),
 'store': ('#9B7A3D', '#F5ECD9'),
}
parts = []
def entity(x, y, w, title, rows, kind='table', sub=None):
    border, head = C[kind]
    h = HDR + ROW*len(rows) + PAD
    parts.append(f'<g><rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" fill="#fff" stroke="{border}" stroke-width="1.6"/>')
    parts.append(f'<path d="M{x},{y+HDR} V{y+8} Q{x},{y} {x+8},{y} H{x+w-8} Q{x+w},{y} {x+w},{y+8} V{y+HDR} Z" fill="{head}" stroke="{border}" stroke-width="1.6"/>')
    parts.append(f'<text x="{x+12}" y="{y+22}" class="t">{e(title)}</text>')
    if sub: parts.append(f'<text x="{x+w-12}" y="{y+22}" class="sub" text-anchor="end">{e(sub)}</text>')
    for i, (name, typ, tag, req) in enumerate(rows):
        ry = y + HDR + ROW*i + 17 + 2
        if i % 2 == 1:
            parts.append(f'<rect x="{x+1.5}" y="{y+HDR+ROW*i+3}" width="{w-3}" height="{ROW}" fill="#F6F8F6"/>')
        star = '•' if req else ' '
        parts.append(f'<text x="{x+10}" y="{ry}" class="r"><tspan class="req">{star}</tspan> {e(name)}</text>')
        tx = x + w - 12
        if tag:
            parts.append(f'<text x="{tx}" y="{ry}" class="tag" text-anchor="end">{e(tag)}</text>')
            tx -= 9*len(tag)*0.68 + 10
        parts.append(f'<text x="{tx}" y="{ry}" class="ty" text-anchor="end">{e(typ)}</text>')
    parts.append('</g>')
    return h

def line(pts, label=None, lx=None, ly=None, dashed=False, anchor='middle', l1=None, l2=None):
    d = 'M' + ' L'.join(f'{a},{b}' for a, b in pts)
    dash = ' stroke-dasharray="6 5"' if dashed else ''
    parts.append(f'<path d="{d}" fill="none" stroke="#666" stroke-width="1.5"{dash}/>')
    if label:
        for k, ln in enumerate(label.split('\n')):
            parts.append(f'<text x="{lx}" y="{ly + k*15}" class="lbl" text-anchor="{anchor}">{e(ln)}</text>')
    # cardinality at ends
    if l1: parts.append(f'<text x="{l1[0]}" y="{l1[1]}" class="card">{e(l1[2])}</text>')
    if l2: parts.append(f'<text x="{l2[0]}" y="{l2[1]}" class="card">{e(l2[2])}</text>')

# ---- connectors first (drawn under boxes)
# users -> reminder_days
line([(420,200),(420,225),(210,225),(210,250)], '7 rows, seeded by trigger', 300, 218, l1=(426,218,'1'), l2=(216,244,'7'))
# users -> rooms
line([(580,200),(580,225),(790,225),(790,250)], 'owns', 690, 218, l1=(586,218,'1'), l2=(796,244,'0..*'))
# users -> plants
line([(500,200),(500,470)], 'owns', 506, 330, anchor='start', l1=(506,218,'1'), l2=(506,464,'0..*'))
# rooms -> plants
line([(790,386),(790,430),(620,430),(620,470)], 'contains\n(delete room → plants go to No Room)', 790, 450, l1=(796,404,'0..1'), l2=(626,464,'0..*'))
# plants -> photos
line([(670,560),(735,560)], 'photo_path', 702, 552, dashed=True, l1=(674,577,'0..1'), l2=(712,577,'0..1'))
# plants -> waterings
line([(420,767),(420,805),(220,805),(220,840)], 'has  ·  delete plant cascades', 320, 798, l1=(426,785,'1'), l2=(226,834,'0..*'))
# plants -> postponements
line([(580,767),(580,805),(780,805),(780,840)], 'has  ·  delete plant cascades', 680, 798, l1=(586,785,'1'), l2=(786,834,'0..*'))

# ---- entities
entity(380, 110, 240, 'auth.users', [
    ('id','uuid','PK',True), ('email','text','',False)], 'auth', 'Supabase Auth')
entity(50, 250, 320, 'reminder_days', [
    ('owner_id','uuid','PK FK',True), ('weekday','smallint 1–7','PK',True),
    ('time','time = 09:00','',True), ('enabled','bool = true','',True)])
entity(630, 250, 320, 'rooms', [
    ('id','uuid','PK',True), ('owner_id','uuid','FK',True),
    ('name','text 1–40, unique','',True), ('created_at','timestamptz','',True)])
entity(310, 470, 360, 'plants', [
    ('id','uuid','PK',True), ('owner_id','uuid','FK',True), ('room_id','uuid, nullable','FK',False),
    ('name','text 1–40','',True), ('species','text','',False), ('light_need','enum','',False),
    ('watering_interval_days','int 1–60','',True), ('notes','text','',False),
    ('photo_path','text','',False), ('icon','text, 1 of 24 names','',False),
    ('created_at','timestamptz','',True)])
entity(735, 490, 230, 'plant-photos', [
    ('{owner_id}/{plant_id}.jpg','',''  ,False), ('private bucket','',''  ,False),
    ('owner-only access','',''  ,False)], 'store', 'Supabase Storage')
entity(50, 840, 340, 'waterings', [
    ('id','uuid','PK',True), ('owner_id','uuid','FK',True), ('plant_id','uuid','FK',True),
    ('watered_at','timestamptz, not future','',True), ('note','text ≤ 280','',False)])
entity(610, 840, 340, 'postponements', [
    ('id','uuid','PK',True), ('owner_id','uuid','FK',True), ('plant_id','uuid','FK',True),
    ('created_at','timestamptz','',True), ('days','int 1–14','',True), ('note','text ≤ 280','',False)])

# light_need note
parts.append('<g><rect x="50" y="520" width="230" height="96" rx="6" fill="#FFFBEA" stroke="#C9B458"/>'
             '<text x="62" y="542" class="nt"><tspan font-weight="600">light_need</tspan> (nullable)</text>'
             '<text x="62" y="562" class="nt">low · medium · bright_indirect</text>'
             '<text x="62" y="580" class="nt">direct_sun · adaptable</text>'
             '<text x="62" y="602" class="nt" fill="#777">— shown as “Not set” if null</text></g>')
parts.append('<path d="M280,568 L310,568" stroke="#C9B458" stroke-dasharray="4 4"/>')

# derived note
ny = 1060
parts.append(f'<g><rect x="50" y="{ny}" width="900" height="132" rx="8" fill="#FFFBEA" stroke="#C9B458"/>'
  f'<text x="70" y="{ny+28}" class="t">Derived on the device, never stored</text>'
  f'<text x="70" y="{ny+54}" class="nt"><tspan font-weight="600">Last Watered</tspan> = latest waterings.watered_at for the plant</text>'
  f'<text x="70" y="{ny+76}" class="nt"><tspan font-weight="600">Due Date</tspan> = max( Last Watered + watering_interval_days ,  latest postponement after it: created_at + days )</text>'
  f'<text x="70" y="{ny+98}" class="nt"><tspan font-weight="600">Projected Due Dates</tspan> = Due Date + n × interval, next 30 days (Calendar only)</text>'
  f'<text x="70" y="{ny+120}" class="nt"><tspan font-weight="600">Care Tips</tspan> ship in the app bundle (Tips.json), no table</text></g>')

svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
<style>
 text {{ font-family: -apple-system, "Helvetica Neue", Helvetica, Arial, sans-serif; fill:#222; }}
 .h1 {{ font-size:24px; font-weight:700; }}
 .h2 {{ font-size:13.5px; fill:#555; }}
 .t {{ font-size:15px; font-weight:700; }}
 .sub {{ font-size:11px; fill:#555; font-style:italic; }}
 .r {{ font-size:13px; font-family: Menlo, "SF Mono", monospace; }}
 .req {{ fill:#3D6B4F; font-weight:700; }}
 .ty {{ font-size:12px; fill:#666; }}
 .tag {{ font-size:10.5px; font-weight:700; fill:#9B3D3D; }}
 .lbl {{ font-size:12px; fill:#444; font-style:italic; }}
 .card {{ font-size:11.5px; font-weight:700; fill:#3D6B4F; }}
 .nt {{ font-size:13px; fill:#333; }}
</style>
<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>
<text x="50" y="44" class="h1">Plant Watering Helper — Data Model</text>
<text x="50" y="68" class="h2">Everything below lives in one hosted Supabase project. Every row and photo is private to its owner.   • = required</text>
<g transform="translate(50,84)">
 <rect x="0" y="0" width="12" height="12" fill="{C['auth'][1]}" stroke="{C['auth'][0]}"/><text x="18" y="11" class="ty">Sign-in accounts (Supabase Auth)</text>
 <rect x="230" y="0" width="12" height="12" fill="{C['table'][1]}" stroke="{C['table'][0]}"/><text x="248" y="11" class="ty">App data tables (Supabase Postgres, row-level security)</text>
 <rect x="580" y="0" width="12" height="12" fill="{C['store'][1]}" stroke="{C['store'][0]}"/><text x="598" y="11" class="ty">Plant photos (Supabase Storage)</text>
</g>
{''.join(parts)}
</svg>'''
SANS='font-family="Helvetica Neue, Helvetica, Arial, sans-serif"'
MONO='font-family="Menlo, monospace"'
STY={
 'h1':f'{SANS} font-size="24" font-weight="bold" fill="#222"',
 'h2':f'{SANS} font-size="13.5" fill="#555"',
 't':f'{SANS} font-size="15" font-weight="bold" fill="#222"',
 'sub':f'{SANS} font-size="11" font-style="italic" fill="#555"',
 'r':f'{MONO} font-size="13" fill="#222"',
 'req':'fill="#3D6B4F" font-weight="bold"',
 'ty':f'{SANS} font-size="12" fill="#666"',
 'tag':f'{SANS} font-size="10.5" font-weight="bold" fill="#9B3D3D"',
 'lbl':f'{SANS} font-size="12" font-style="italic" fill="#444"',
 'card':f'{SANS} font-size="11.5" font-weight="bold" fill="#3D6B4F"',
 'nt':f'{SANS} font-size="13" fill="#333"',
}
import re
svg=re.sub(r'<style>.*?</style>','',svg,flags=re.S)
svg=re.sub(r'class="(\w+)"',lambda m:STY[m.group(1)],svg)
# explicit fills from notes override defaults: drop duplicate fill (keep last)
def dedupe(tag):
    t=tag.group(0)
    fills=re.findall(r' fill="[^"]*"',t)
    if len(fills)>1:
        for f in fills[:-1]: t=t.replace(f,'',1)
    return t
svg=re.sub(r'<(text|tspan)[^>]*>',dedupe,svg)
open(out, 'w').write(svg)
