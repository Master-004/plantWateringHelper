# Field Guide content pass — 2026-11-14

Implemented 48 Light and Water lessons across all 24 guide entries. The annotated botanical plate serves as Identifying features; the separate list contains Light, Watering and Plant health. Existing Identify navigation remains supported. No database schema or scheduling algorithm changed.

## Editorial corrections

- Watering recommendations depend on mix moisture, light, drainage and growth rather than a fixed calendar. Notifications, House, Calendar and Add/Edit now describe soil checks. The Water action still logs actual watering.
- Parlor Palm: several trunks commonly represent several seedlings in one pot.
- African Violet: flower lobes and double cultivars; Echeveria: avoid absolute claims about powdery coating recovery.
- Pothos and Jade: clarified nodes; String of Pearls: removed an uncertain flower-organ claim.
- Orchids: nearly dry bark/moss; aerial-root colour alone does not decide watering. Flower fading is separated from wrinkled leaves. Root texture is more useful than colour alone.
- Removed support as a generic explanation for limp Pothos, Heartleaf Philodendron and Money Tree foliage.
- Leaf spots: observe spread and check for pests before treatment or automatic leaf removal.
- Cacti: inspection avoids touching spines or glochids.
- Reworked all 10 practical tips, including light categories, humidity, drainage and repotting.

## Sources and scope

Species sources are linked from the identifying plate and care lessons. Health also links University of Maryland Extension and UC IPM. Source review is editorial: all anatomy and health artwork/markers remain draft and unverified. It does not certify the accuracy of generated illustrations.

The data contains 115 anatomy labels and 86 health cards across 24 entries. Text was reviewed separately from visual label placement. No label coordinates or illustration assets were changed in this pass.

Sources differ in growing assumptions. In particular, the String of Pearls lesson follows the RHS advice to let mix dry between waterings without prolonged severe drying, rather than treating the NC State moisture wording as a universal instruction. Genus-level entries (Echeveria, Aglaonema, Goeppertia) cannot specify every cultivar; Dracaena guidance is scoped to the pictured D. fragrans group and orchid guidance to Phalaenopsis.

| Plant | Reference |
|---|---|
| Monstera | [NC State Extension: Monstera](https://plants.ces.ncsu.edu/plants/monstera-deliciosa/) |
| Snake Plant | [NC State Extension: Snake Plant](https://plants.ces.ncsu.edu/plants/dracaena-trifasciata/) |
| Pothos | [NC State Extension: Pothos](https://plants.ces.ncsu.edu/plants/epipremnum-aureum/) |
| Echeveria | [NC State Extension: Echeveria](https://plants.ces.ncsu.edu/plants/echeveria/) |
| Spider Plant | [NC State Extension: Spider Plant](https://plants.ces.ncsu.edu/plants/chlorophytum-comosum/) |
| Heartleaf Philodendron | [NC State Extension: Heartleaf Philodendron](https://plants.ces.ncsu.edu/plants/philodendron-hederaceum/) |
| Peace Lily | [NC State Extension: Peace Lily](https://plants.ces.ncsu.edu/plants/spathiphyllum/) |
| ZZ Plant | [NC State Extension: ZZ Plant](https://plants.ces.ncsu.edu/plants/zamioculcas-zamiifolia/) |
| Rubber Plant | [NC State Extension: Rubber Plant](https://plants.ces.ncsu.edu/plants/ficus-elastica/) |
| Fiddle Leaf Fig | [NC State Extension: Fiddle Leaf Fig](https://plants.ces.ncsu.edu/plants/ficus-lyrata/) |
| Dracaena | [NC State Extension: Dracaena](https://plants.ces.ncsu.edu/plants/dracaena-fragrans/) |
| Money Tree | [NC State Extension: Money Tree](https://plants.ces.ncsu.edu/plants/pachira-aquatica/) |
| Parlor Palm | [NC State Extension: Parlor Palm](https://plants.ces.ncsu.edu/plants/chamaedorea-elegans/) |
| Chinese Evergreen | [NC State Extension: Chinese Evergreen](https://plants.ces.ncsu.edu/plants/aglaonema/) |
| Aloe Vera | [NC State Extension: Aloe Vera](https://plants.ces.ncsu.edu/plants/aloe-vera/) |
| Jade Plant | [NC State Extension: Jade Plant](https://plants.ces.ncsu.edu/plants/crassula-ovata/) |
| Golden Barrel Cactus | [RHS: Golden Barrel Cactus](https://www.rhs.org.uk/plants/6253/echinocactus-grusonii/details) |
| Bunny Ear Cactus | [NC State Extension: Bunny Ear Cactus](https://plants.ces.ncsu.edu/plants/opuntia-microdasys/) |
| String of Pearls | [NC State Extension: String of Pearls](https://plants.ces.ncsu.edu/plants/curio-rowleyanus/); [RHS: Growing String of Pearls](https://www.rhs.org.uk/plants/string-of-beads/how-to-grow-string-of-beads) |
| African Violet | [NC State Extension: African Violet](https://plants.ces.ncsu.edu/plants/streptocarpus-ionanthus/) |
| Anthurium | [NC State Extension: Anthurium](https://plants.ces.ncsu.edu/plants/anthurium-andraeanum/) |
| Calathea | [NC State Extension: Calathea](https://plants.ces.ncsu.edu/plants/goeppertia/) |
| Moth Orchid | [NC State Extension: Moth Orchid](https://plants.ces.ncsu.edu/plants/phalaenopsis/); [American Orchid Society: Phalaenopsis care](https://www.aos.org/orchid-care/care-sheets/phalaenopsis-culture-sheet) |
| Polka Dot Plant | [NC State Extension: Polka Dot Plant](https://plants.ces.ncsu.edu/plants/hypoestes-phyllostachya/); [Wisconsin Extension: Polka Dot Plant](https://hort.extension.wisc.edu/articles/polka-dot-plant-hypoestes-phyllostachya/) |

General references: [UMD watering and root stress](https://www.extension.umd.edu/resource/overwatered-indoor-plants), [UC IPM houseplant problems](https://ipm.ucanr.edu/home-and-landscape/houseplant-problems/), [NC State botany](https://content.ces.ncsu.edu/extension-gardener-handbook/3-botany), [Illinois lighting](https://extension.illinois.edu/houseplants/lighting), [Iowa humidity](https://yardandgarden.extension.iastate.edu/faq/how-can-i-raise-relative-humidity-indoors-my-houseplants), [Missouri care](https://extension.missouri.edu/publications/g6510), [RHS houseplants](https://www.rhs.org.uk/plants/types/houseplants/growing-guide).

## Validation and remaining work

- All 48 botanical/health image resources exist and match recorded dimensions; all 24 lesson records are complete.
- Added regression coverage for complete care lessons, plate-based identification, and orchid root-colour advice; updated reminder text expectations and Watering UI smoke test.
- Passed 74 standalone core and guide assertion bodies, using the current models and bundled JSON. UIKit image tests were checked separately by reading the 48 asset files and dimensions.
- Passed isolated SwiftUI type checking for the changed screens using the iOS SDK and cached dependency modules. This is not a complete Xcode build or native XCTest run.
- iOS device/Simulator functional checks remain deferred at your request. Botanical verification of artwork and hotspot placement remains separate; missing pest/shared-care art is unchanged.
