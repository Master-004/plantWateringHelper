# SwiftUI implementation handoff — shared Problems lessons

## Read this first
This is a **content/artwork handoff**, not an in-place update of your Xcode project. It introduces seven reusable Problems lessons and five **generated artwork candidates pending user approval**. Existing 86 plant-health cards remain **draft** until their own numbered-panel review and verification. Do not set `verified: true` automatically.

## Files
- `PROBLEM_LESSONS.json` / `.md`: seven problem lessons with observations, multiple possible causes, checks, actions, normal notes, and related card headings.
- `REUSE_MAPPING.csv`: exact names and card-heading matches grounded in the supplied `HEALTH_CARDS_REVIEW.md`.
- `ART_MANIFEST.json`: five art candidates; use only after visual approval.
- `artwork/*.png`: standalone art candidates; no labels should be embedded.
- `contact-sheet.jpg`: all five candidate artworks.

## Suggested SwiftUI integration
1. **Inspect** current Field Guide architecture and the real `FieldGuideHealth.json` first. Do not create parallel health-card objects or modify verified flags.
2. Add a separate `FieldGuideProblem` model or adapt the existing lesson model, with `id`, `title`, `summary`, `whatYouMaySee`, `possibleCauses`, `whatToCheck`, `firstSteps`, `normalNote`, `imageId?`, and `existingExamples`.
3. Import `PROBLEM_LESSONS.json` with stable IDs, not array indices. Keep the JSON as the content source of truth.
4. Resolve each `existingExamples` pair by existing species identifier and health-card identifier; review-sheet names are for matching only and are **not** verified IDs.
5. Display shared lesson content above existing species examples, allowing a user to open the already-implemented health-card view. No duplicative health-card content.
6. If the existing card panel is a `no marker` card or a newly added `➕` card, display that caveat until verified rather than implying a matching numbered panel.
7. Add a cross-link from the relevant plant-health pages to the shared problem lesson only when the mapping is well-supported. Do not infer a diagnostic conclusion from one symptom.
8. Keep educational warnings in SwiftUI code, not in the artwork. `imageId` is optional; when null, reuse existing species examples rather than adding unapproved graphics.
9. Make `What you see`, `Possible causes`, and `What to check` distinguishable and VoiceOver accessible. Offer short paragraph text before accordions/expanders.
10. Test data decoding and broken card/image references; visually review on iPhone SE/small screen and large text; build in Xcode. No changes to the Shelf UI.

## Accuracy and product-specific cautions
- Wet/dry appearance alone is not diagnostic. Inspect medium, roots, drainage and context before suggesting action.
- For cacti, inspect pads or stems instead of asking users to squeeze a *leaf*; avoid touching bunny-ear glochids.
- For orchids, refer to bark/moss growing medium, not ordinary soil; silver roots when dry can be healthy.
- Light: gradual acclimation; full sun can be appropriate for species that tolerate it, so avoid blanket 'sun is bad' statements.
- Pale new growth often is normal; do not claim low nutrients or iron deficiency from color alone.
- Seasons: less light often means less water use, but judge the individual plant and its growing conditions rather than setting a fixed calendar interval.
- Humidity: a humidifier can help; misting is not a reliable long-term way to raise room humidity. Avoid making 'group plants' a universal treatment for infections or crowding.
- Art candidate `too-wet` shows standing saucer water as an example of prolonged excess; water briefly draining after a thorough watering is **normal**.
- The season/room-collage art is conceptual, not a precise environmental measurement. App copy should not imply a bedroom is inherently too dark or a bathroom inherently humid enough.

## Source / editorial provenance
Health-card titles and normal notes come from `HEALTH_CARDS_REVIEW.md` supplied by user. General plant-care reasoning was cross-checked against Virginia Tech Extension, UC IPM, Iowa State Extension, and Kansas State Extension (links in `REFERENCES.md`). All newly authored lesson copy is editorial draft; not yet user-approved or code-integrated.
