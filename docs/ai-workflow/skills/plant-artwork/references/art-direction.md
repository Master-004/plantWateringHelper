# Plant artwork reference and prompt recipes

Read the sections needed for the active asset type. Match selected current exemplars; dimensions and composition below are recommendations unless the owner specifies them.

## Pack identity and context

Use a stable lowercase hyphenated guide slug (example `boston-fern`) and a distinct icon key with only lowercase letters/underscores, up to 40 characters (example `boston_fern`). The current SQL icon field has that format constraint. Inspect `PlantIcon.guideSpeciesID` because existing names are not always mechanically convertible.

Current outputs use warm cream study plates, natural greens, softly realistic botanical rendering and pale cream ceramic pots where present. The plant icon is a standalone transparent cutout. Study and health plates are larger educational compositions, not tiny avatars. Do not turn an entire study plate into a shelf icon.

## Transparent shelf/profile icon

Suggested square canvas, ideally 1024×1024 or matching the current chosen icon exemplar; verify the tool’s actual output. Entire plant, pot and trailing foliage within frame; enough breathing room to avoid clipping. Similar front/three-quarter viewpoint and pale ceramic pot to accepted icons. No shelf, room, ground plane, baked cast shadow, labels, watermark or checkerboard. App adds offset shadows; a baked floor shadow interferes with shelf contact. Natural shading within plant/pot is welcome. Relative plant scale is tuned in app rather than forcing every species to the same visible height.

Prompt recipe:

> Create one isolated botanical app icon of [verified plant identity/cultivar], matching the attached accepted icon’s softly realistic botanical rendering, natural foliage and pale cream ceramic pot. Show [verified diagnostic morphology] with [growth habit]. Preserve the entire pot and all foliage, including trailing tips, with clear margins on a square canvas. True transparent background with clean alpha edges. No floor, shelf, cast shadow outside the object, text, labels, arrows or border. The pot’s lower edge must be clearly visible for shelf alignment. Do not import the reference species’ leaf shape.

## Botanical identifying/anatomy plate

Opaque warm cream background, full aspect-fit display. Choose square or landscape to suit the species and match accepted plates. One clear main plant with a few purposeful close-ups of **visible, verifiable** structures (not an arbitrary requirement of six). Keep areas available for app-rendered markers; no baked lettering, numbered circles or leader lines. Avoid roots/rhizomes hidden inside pots unless a separate reference-supported exposed study is deliberately included. The main annotated plate serves Identifying features; no duplicate Identify essay.

Prompt recipe:

> Make a warm cream botanical study plate of [verified identity], matching the attached accepted field-guide plate’s rendering and restrained composition. Include a clear main plant and separate close-ups of [source-verified visible structures]. Make those structures accurate and distinct at full size. Keep the composition uncropped with clean spacing and quiet background around small structures for later interactive labels. No text, numbers, captions, arrows or decorative border. Do not invent flowers or hidden structures that are not part of the brief.

Hotspots are measured from the final selected image, origin top-left, normalized x/y in 0…1. Marker locations must land on the actual structure. Use offset badges and leader lines for narrow/small structures. If a structure cannot be verified in the image, do not force a label to meet a count. Current tests expect 3–6 draft anatomy labels per entry; any justified exception must update that assumption during integration.

## Health comparison plate

Opaque cream background and the same species/cultivar/pot rendering. A healthy reference plus a small, readable set of source-supported **observable symptoms**. Preserve normal cultivar colouring in comparisons, and distinguish normal ageing where relevant. Avoid a visually overwhelming panel grid. Match the chosen existing health exemplar rather than assuming a universal layout.

Prompt recipe:

> Create a botanical health comparison plate for [verified identity/cultivar] on a warm cream background, visually matching the attached accepted health plate. Include a healthy reference and clearly separated studies showing [specific source-supported visible symptoms]. Preserve the normal [variegation/leaf form] so it is not misrepresented as damage. Show observable appearances rather than named disease diagnoses; do not imply one symptom proves one cause. Keep all structures uncropped, leaving quiet space for app markers. No labels, disease names, text, numbers, arrows or watermark. Do not depict a symptom that cannot be rendered reliably for this plant.

Cards accompanying the art need `whatYouSee`, several plausible `possibleCauses`, practical `whatToCheck`, and normal variation when relevant. Water/drought symptoms can overlap. Do not label spathes petals, cactus pads leaves, or normal variegation chlorosis. Orchid aerial-root colour alone does not establish watering need. Avoid prompts/actions that encourage touching spines/glochids. Record source support for symptoms independently of the artwork.

## Manifest template

This is a staging manifest, not a replacement schema for existing bundled JSON. Fill measured values; keep unavailable values null. No placeholder value is a verified coordinate.

```json
{
  "request_id": null,
  "guide_species_id": "boston-fern",
  "icon_key": "boston_fern",
  "common_name": "Boston fern",
  "scientific_name": "Nephrolepis exaltata",
  "cultivar": null,
  "sources": [],
  "reviewed_at": null,
  "assets": [
    {
      "role": "icon",
      "file": "boston_fern-icon-v1.png",
      "width": null,
      "height": null,
      "has_alpha": null,
      "prompt_file": "icon-prompt.txt",
      "review_status": "draft"
    }
  ],
  "shelf_placement": {
    "pot_bottom_y": null,
    "pot_center_x": null,
    "relative_scale": null,
    "visually_checked": false
  },
  "anatomy_review": "draft",
  "health_review": "draft",
  "missing_deliverables": []
}
```

For a full pack add botanical and health asset records. Store the exact final prompts and reference filenames/checksums when practical; the manifest should make it possible to trace accepted outputs. Keep operator/private requester details out of shareable art packs.

## Delivery checks

Return selected assets and preview, their real dimensions/formats, source references, measured candidate shelf geometry, visible structures/symptoms that can be labeled, uncertainties, and missing work. User style approval and a botanical accuracy review are different statuses. Shared care graphics and room presets should follow their own scope; room categories never establish actual growing conditions.
