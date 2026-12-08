---
name: plant-artwork
description: Prepare and generate consistent plant icon, botanical study, and health illustration packs for Plant Watering Helper, including reviewed references, shelf anchors, and integration manifests. Use for new requested plants or deliberate artwork replacements.
---

# Plant artwork fulfillment

Produce a coherent asset pack for a named plant request. This skill is packaged with the project documentation; supply this file to a compatible assistant or install the folder through that assistant’s supported skill mechanism. It is not automatically registered merely by existing under docs. In a chat without skill support, attach/paste this file and its relevant reference along with the exemplar images.

Read [art direction and prompt recipes](references/art-direction.md) for the requested asset types. If working in the project, also read `docs/3-features/PLANT_REQUESTS.md`, current guide JSON and the actual exemplar assets. Treat old art-pack READMEs as historical: current catalog metadata and accepted replacements take precedence. Do not launch database operations or publish a catalog as a side effect of making art.

## Establish the brief

Use the requested common name, scientific identity/group, cultivar if known, request ID if available, and scope (icon only or a full guide entry). Resolve ambiguous names before generating an educational plate; icon decoration alone must not establish a user's saved plant identity. Check botanical morphology and care claims against primary botanical/extension references, storing URLs and review date. Record unresolved uncertainty rather than filling gaps from the generated image.

Select one accepted icon, botanical plate and/or health plate from the current app as visual references, depending on scope. Inspect those images before using them. If the chat cannot access local files, request the specific needed references. Match warmth, rendering, pot material, viewpoint and detail density; do not copy another species’ structures.

## Generate the requested assets

Use available native image-generation/editing tools, following their actual schemas and any applicable imagegen skill. Generate directly when the brief is complete. Do not claim to have generated files if the tool is unavailable: produce the brief/prompts and state that generation is pending. Prefer native tools; use an API/CLI only when the user chose that route. Do not ask for API credentials for a native image tool.

A full pack normally has three distinct outputs: transparent shelf/profile icon, opaque cream botanical study plate, and opaque cream health comparison plate. Shared-care/pest illustrations are separate reusable packs; generate them only if requested. Use separate images rather than a contact sheet as the shipped assets. For a transparency request, produce real alpha, not a checkerboard or cream fill. Generated candidates are drafts; source verification, visual review and user selection are separate states.

Render text, numbers, arrows and hotspot labels in the app, never baked into artwork. Health art depicts observable appearances, not a disease verdict. If a requested symptom is not visible in the final image, omit its marker and record that fact; do not invent a coordinate or describe a healthy panel as damaged.

## Inspect and package

Inspect each actual output, including at thumbnail size. Check species/cultivar morphology, silhouette and overlapping structures, pot base contact, alpha/halos, image bounds, cream background consistency, and symptom differences from normal variegation/ageing. Verify actual image dimensions and file format; do not promise a generated tool will return an exact requested size. Preserve originals and put selected versions inside the project/workspace when authorized, not only in temporary generation storage. Save replacements with versioned filenames until selected; do not overwrite accepted assets incidentally.

For the icon, measure the visible pot’s bottom Y and center X in normalized coordinates of the full square canvas. Trailing foliage is not the pot bottom. Propose a relative shelf scale based on a believable young indoor collection, not adult plant heights. Preview with the existing Monstera and a small succulent at three per shelf, plus narrower and accessibility layouts. Values remain candidates until visually checked.

Deliver actual generated files, a preview if supported, and a small manifest following the reference template. Record sources, prompts, dimensions, transparency, distinct guide slug/icon key, proposed shelf anchors and review states. Include a checklist of missing content if only the icon was requested. Never mark artwork or coordinates botanicallyVerified based solely on generation or visual style approval.

App import, care copy, migrations, request-status updates and release publication happen only when included in the active task. A usable art pack alone does not fulfill a request for an installed app. When integration is requested, inspect the enum/switch/JSON/test points in `docs/3-features/PLANT_REQUESTS.md`, retain fallback compatibility and verify the selected assets in context.

## Example invocation

“Use the plant-artwork skill for a Boston fern request. Prepare a full pack matching the attached accepted icon, botanical and health references. Source-check the morphology, generate the three draft assets, measure candidate shelf anchors, and return the manifest and review notes. Do not import or publish yet.”
