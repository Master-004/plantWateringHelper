# SwiftUI integration notes — for the implementation agent

## Recommended data model

```swift
struct BotanicalPlant: Identifiable, Decodable {
    let id: String
    let displayName: String
    let scientificName: String
    let imageName: String
    let assetKind: String
}

struct PlantPart: Identifiable, Decodable {
    let id: String
    let label: String
    let explanation: String
    let x: CGFloat   // 0...1 relative to the original image
    let y: CGFloat   // 0...1 relative to the original image
}
```

Map JSON manifest fields `display_name`, `scientific_name`, `asset_path`, and `asset_kind` into your app's naming conventions. Recommended image asset names: `botanical_monstera`, `botanical_snake_plant`, etc.

## Full plate view

```swift
struct BotanicalPlateView: View {
    let imageName: String

    var body: some View {
        Image(imageName)
            .resizable()
            .scaledToFit()
            .accessibilityLabel("Botanical illustration")
    }
}
```

Don't crop the image with `.scaledToFill()` on the anatomy page: most images have inset details on the right/bottom that would disappear.

## Tap-to-learn anatomy

1. Show the image `scaledToFit` inside a measured frame.
2. Compute the **actual fitted image rectangle**, not the whole parent screen, before positioning labels.
3. Place tappable markers based on verified normalized (0...1) coordinates in that fitted rectangle.
4. Open a popover/sheet with the part's name and a short, plain-language explanation. Use 44×44 pt minimum touch targets and semantic accessibility labels.
5. When zooming and panning, keep marker coordinates in the same transformed image coordinate space.
6. A part that is hidden (e.g. underground rhizome in a full potted plant) should not have a misleading visible hotspot; use a separate cutaway in a later release.

Example *positioning concept only* (hotspots must be checked for each image):

```swift
struct AnatomyStudyView: View {
    let imageName: String
    let imagePixelSize: CGSize
    let parts: [PlantPart]
    @State private var selected: PlantPart?

    var body: some View {
        GeometryReader { proxy in
            let available = proxy.size
            let scale = min(available.width / imagePixelSize.width,
                            available.height / imagePixelSize.height)
            let fit = CGSize(width: imagePixelSize.width * scale,
                             height: imagePixelSize.height * scale)

            ZStack {
                Image(imageName)
                    .resizable()
                    .frame(width: fit.width, height: fit.height)

                ForEach(parts) { part in
                    Button {
                        selected = part
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Learn about \(part.label)")
                    .position(x: part.x * fit.width, y: part.y * fit.height)
                }
            }
            .frame(width: fit.width, height: fit.height)
            .position(x: available.width / 2, y: available.height / 2)
        }
        .sheet(item: $selected) { part in
            VStack(alignment: .leading, spacing: 12) {
                Text(part.label).font(.title2.bold())
                Text(part.explanation)
            }
            .padding()
            .presentationDetents([.medium])
        }
    }
}
```

## Suggested page architecture

- **Learn**: `Botanical Field Guide`, `Plant Care Basics`, `Pests & Problems`
- **Species overview**: common and scientific names, plate, brief orientation, 4 lesson rows
- **Lesson 1 — Meet your plant**: identifying features and growth habit, use plate and details
- **Lesson 2 — Light**: shared light illustration, plant-specific guidance from vetted content
- **Lesson 3 — Water**: shared moisture/soil illustration, individualized guidance (do not blindly water on calendar)
- **Lesson 4 — Observe**: symptom descriptions, what to check, then later a verified symptom illustration
- **Anatomy**: interactive visible structures; separate root cutaways only when required

## Asset policy

- Keep the original high-resolution studies unchanged; the app should render their text.
- Generate lightweight thumbnails for any scrolling grid, or let image pipelines cache downsampled images.
- Standardize the on-screen aspect ratio at 1:1 (source files are square); account for transparent fallback margins.
- Mark `needs_matching_study_regeneration` in the manifest as an art QA backlog entry.
- Users should always be able to read the guide with Reduce Motion enabled and without sounds.

## Test checklist

- Test at small iPhone widths and with Dynamic Type / VoiceOver.
- No hotspot should obscure a small anatomical feature or appear over blank background.
- Verify botanical labels against the picture, especially spadix/spathe, aerial root/node, leaflet/leaf, pseudostem/rhizome.
- Do not imply each visual sign has one certain cause; care lessons should describe observations and next checks.
- Check alpha transparency and background blend on every species. The three fallback illustrations won't look exactly like the cream study plates.
- Ensure all image names and paths in `manifest.json` exist.
