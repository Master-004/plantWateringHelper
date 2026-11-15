# Interactive Botanical Anatomy — SwiftUI Agent Handoff

## Goal
Implement an accessible, reusable **interactive anatomy experience** for the plant-watering app's Botanical Field Guide using the **24 existing botanical study images**. This is an implementation task, **not an image-generation task**. Users should be able to tap anatomical features in an illustration to learn the plant part's name, function, and an observation tip.

## Established design decisions
- Use the existing high-fidelity botanical study artwork. It depicts a full plant, often with close-up detail studies, on a warm cream background. Do **not** regenerate it or mistake these study plates for the separate transparent shelf icons.
- Keep educational copy, annotations, markers, leader lines, and interactive elements in **SwiftUI/code**, not baked into the PNGs.
- Preserve the app's minimalist, warm botanical aesthetic. Do not add stickers, excessive animations, heavy shadows, gamified streaks, or decorative icons that distract from the plant.
- The study PNGs are generally **square** but may have *opaque cream backgrounds*. Treat transparency as a property to verify, not an assumption.
- Species names, artwork references, and research content may already be defined in the app or supplied asset manifests. **Inspect and reuse** existing models, navigation, asset catalogs, and lesson components before adding new architecture.

## Scope
### In scope
1. Reusable anatomy screen for any species that has an image and verified part annotations.
2. Data-driven part definitions: `id`, `displayName`, `shortDescription`, `observationTip`, normalized hotspot position, and optional visual target bounds / source notes.
3. Tappable and keyboard/VoiceOver-accessible hotspots, visual selection state, and an explanation panel (or sheet on small screens).
4. Placement that stays accurate as the illustration resizes across iPhone sizes, portrait/landscape, and Dynamic Type.
5. Draft annotation data for *visible* parts in each botanical study, with review status tracked. **Do not fabricate exact coordinates or confirm anatomical identifications without inspecting the relevant artwork.**
6. Documentation and tests for coordinate mapping, small-screen usability, and missing images/data.

### Not in scope
- Generating, modifying, or cropping the 24 images unless an actual file requirement makes that necessary and is explicitly approved.
- Adding hidden-root cutaways or inventing anatomically unseen features.
- Definitive diagnosis based on discolored leaves.
- Rewriting the whole Field Guide, changing plant-care recommendations, or adding gamification.

## Suggested data model
Adapt names to existing app conventions. A JSON-backed model is fine, but Swift `Codable` models are preferable to stringly typed UI content.

```swift
import Foundation

struct AnatomyGuide: Codable, Identifiable {
    let speciesId: String
    let imageName: String  // Asset Catalog name; or asset path if current loader uses paths
    let parts: [AnatomyPart]
    var id: String { speciesId }
}

struct AnatomyPart: Codable, Identifiable {
    let id: String                 // e.g. "leaf-blade", "petiole", "spadix"
    let displayName: String
    let shortDescription: String  // 1–2 beginner-friendly sentences
    let observationTip: String?   // An optional action the person can try on their real plant
    let x: Double                 // normalized 0...1, relative to ORIGINAL image pixel coordinates
    let y: Double                 // normalized 0...1, relative to ORIGINAL image pixel coordinates
    let reviewStatus: ReviewStatus
}

enum ReviewStatus: String, Codable {
    case draft, botanicallyVerified
}
```

Example **schema only**, not approved coordinates:

```json
{
  "speciesId": "peace-lily",
  "imageName": "study-peace-lily",
  "parts": [
    {
      "id": "spathe",
      "displayName": "Spathe",
      "shortDescription": "A modified leaf that surrounds the flower-bearing spadix.",
      "observationTip": "Find the pale spathe surrounding a central spike.",
      "x": 0.50,
      "y": 0.30,
      "reviewStatus": "draft"
    }
  ]
}
```

The example coordinates are **placeholders only**. Do not ship them as validated hotspots. The part itself is a useful anatomy candidate, but all factual claims and coordinates should be checked before publishing.

## Coordinate system: critical implementation detail
The main historical pitfall is misaligned hotspots. The artwork may be displayed with `.scaledToFit()`, which introduces **letterboxing**. A hotspot at `(x * containerWidth, y * containerHeight)` is incorrect unless the image fills the container exactly.

Use original image dimensions and compute the actual **aspect-fitted image rect** inside the available view.

```swift
import SwiftUI

func aspectFitRect(imageSize: CGSize, containerSize: CGSize) -> CGRect {
    guard imageSize.width > 0, imageSize.height > 0,
          containerSize.width > 0, containerSize.height > 0 else { return .zero }
    let scale = min(containerSize.width / imageSize.width,
                    containerSize.height / imageSize.height)
    let size = CGSize(width: imageSize.width * scale,
                      height: imageSize.height * scale)
    return CGRect(x: (containerSize.width - size.width) / 2,
                  y: (containerSize.height - size.height) / 2,
                  width: size.width,
                  height: size.height)
}

func hotspotPoint(x: Double, y: Double, in fitted: CGRect) -> CGPoint {
    CGPoint(x: fitted.minX + fitted.width * x,
            y: fitted.minY + fitted.height * y)
}
```

For strictly square artwork displayed in a square viewport, this is simpler, but the generic mapping above avoids future surprises. Get each image's **actual pixel dimensions** from its asset metadata / image loader. Avoid hardcoding dimensions from an assumed export preset.

Render hotspots in an overlay aligned to the **same GeometryReader** and coordinate space as the image; position them using the fitted image rect. Do not use `.scaledToFill()` unless you deliberately account for cropping. Keep hotspot views inside the appropriate coordinate space while ensuring any popover can extend beyond it.

## Interaction design
1. Show the complete botanical study image with no markers selected initially; subtle visible dots identify tappable features. Keep markers unobtrusive yet discoverable.
2. Tapping a marker highlights that part and updates a small lower detail panel with its name, a plain-language explanation, and optional observation tip. Use a sheet if text would overlap the drawing on smaller screens.
3. Add an alternate **accessible parts list** beneath the image (e.g. buttons in a `ForEach`) so a user does not need to locate tiny visual markers. Selecting from the list and tapping the image should update the same state.
4. Use at least ~44×44pt hit targets for markers even when the visible dot is smaller; avoid overlapping markers. When parts cluster, prefer one marker plus a list or a zoom/detail mode.
5. VoiceOver: marker button label should include the part name and indicate that activating it opens an explanation. Use meaningful reading order; avoid reading the entire detailed illustration as a giant unlabeled image.
6. Respect Dynamic Type, high contrast, Reduce Motion, and device dark mode without allowing the warm cream artwork to lose legibility.
7. No sound or animation is necessary for MVP. If later added, keep it optional and subdued.

## Screen architecture (adapt to the codebase)
- `AnatomyGuideView`: takes `AnatomyGuide` and renders image, hotspots, and selected description.
- `AnatomyHotspotView`: accessible button with stable ID and selection styling.
- `AnatomyPartDetailView`: name / concise explanation / observation tip.
- `AnatomyGuideRepository`: loads guide data keyed to the app's *existing* species identifiers.
- `AnatomyDebugOverlay` (DEBUG only): show normalized axes/grid and coordinates to place/review points accurately; never ship the debug grid to users.

## Anatomy content rules
- Prefer **3–6 meaningful visible parts per species**. Quantity is not a goal; add only identifiable structures.
- The study plate may contain a full plant on one side and botanical detail panels on the other. Hotspots may point to either, but must land on a visible, unambiguous feature in the actual image.
- Distinguish a **plant part** from its appearance. Examples: "leaf blade" is a part; "variegation" is a pattern, not a separate anatomical organ.
- For Peace Lily and Anthurium, distinguish **spathe** from **spadix**; don't label the colorful spathe as a petal or the whole structure as a conventional flower.
- For cacti, use **stem/pad, rib, areole, glochid or spine** as appropriate; don't label pads as ordinary leaves. Bunny Ear Cactus glochids can cause skin irritation; any observation prompt should not tell users to touch them.
- For ZZ Plant, do **not** put a hotspot on underground rhizomes if they are not shown. The app may include an explanatory note or an optional later cutaway, but no misleading marker.
- For String of Pearls, the bead-like structures are **succulent leaves**; clarify this in the guide.
- For orchids, distinguish **aerial roots**, leaves, and flower spike; ensure you do not confuse a root with a flower stalk.
- If a common name maps to multiple varieties (Calathea, Dracaena, Echeveria, Aglaonema), describe what the **specific pictured variety** visibly supports; avoid claims applicable only to a different cultivar.
- Confirm each part with authoritative botanical references and record the source in the app's research/verification files. Do not treat an AI illustration as scientific proof of a detail.

## Suggested implementation sequence
1. Audit asset names and existing species IDs from the actual project and the provided ZIP manifest. Reuse current loaders and models.
2. Implement the reusable view and positioning calculation with **one species** (Monstera or Peace Lily) and 3–4 verified hotspots.
3. Test on multiple device sizes and with large accessibility text. Confirm dot alignment after rotation and on varying aspect ratios.
4. Add accessible part-list fallback; test with VoiceOver.
5. Create a per-species draft annotation file for all 24 plants *by visually inspecting each image*, with a review flag and source references. Don't invent coordinate values from species names alone.
6. Validate the images and annotations one species at a time, keeping `draft` guides out of production or withholding unverified markers.
7. Wire anatomy navigation into the existing four-lesson flow without replacing the current lessons or duplicating data.

## Acceptance checklist
- [ ] The 24 existing study images are used without regeneration.
- [ ] One reusable anatomy view works for multiple plants.
- [ ] Marker coordinates stay aligned across at least two iPhone sizes and orientation changes.
- [ ] Every displayed hotspot maps to an actually visible structure.
- [ ] No labels, arrows, or educational paragraphs are baked into images.
- [ ] VoiceOver and alternative list navigation work; touch targets are usable.
- [ ] No root/rhizome hotspots are placed on anatomy that isn't shown.
- [ ] All unverified annotations are clearly tracked and not silently published.
- [ ] The established botanical UI styling is preserved.
- [ ] Build succeeds and existing plant-profile navigation remains functional.

## Agent deliverables
1. Working SwiftUI components and wired navigation in the existing project.
2. One fully tested and visually validated pilot anatomy guide.
3. Draft annotation data plus review/source flags for the other species (if artwork accessible), otherwise a template and a precise list of missing inputs.
4. A short integration README describing asset name mapping, how to add a new hotspot, and any remaining work.
5. Brief testing notes (device sizes, accessibility, known limitations).

## Constraints for the coding agent
**Inspect before editing.** Avoid large architectural rewrites or changing existing assets. Ask for missing original files or exact images if image inspection is impossible; do not fabricate placement. If an anatomy detail is uncertain, mark it for botanical review instead of guessing. Keep visual fidelity, readability, accessibility, and maintainability more important than adding decorative interactions.
