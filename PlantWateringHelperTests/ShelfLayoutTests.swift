import Foundation
import Testing
@testable import PlantWateringHelper

@Suite("Room shelf arrangement")
struct ShelfLayoutTests {
    private func plant(_ name: String) -> Plant {
        Plant(id: UUID(), roomID: nil, name: name, species: nil, lightNeed: nil,
              wateringIntervalDays: 7, notes: nil, photoPath: nil, icon: .monstera, createdAt: .now)
    }

    @Test func columnsAdaptToWidthAndAccessibility() {
        #expect(ShelfLayout.columns(width: 288, accessibilityText: false) == 2)
        #expect(ShelfLayout.columns(width: 358, accessibilityText: false) == 3)
        #expect(ShelfLayout.columns(width: 600, accessibilityText: false) == 3)
        #expect(ShelfLayout.columns(width: 700, accessibilityText: false) == 4)   // iPad portrait
        #expect(ShelfLayout.columns(width: 1000, accessibilityText: false) == 5)  // iPad landscape
        #expect(ShelfLayout.columns(width: 1000, accessibilityText: false, largeText: true) == 2)
        #expect(ShelfLayout.columns(width: 358, accessibilityText: false, largeText: true) == 2)
        #expect(ShelfLayout.columns(width: 200, accessibilityText: false) == 1)
        #expect(ShelfLayout.columns(width: 1000, accessibilityText: true) == 1)
        #expect(ShelfLayout.columns(width: -10, accessibilityText: false) == 1)
    }

    @Test func incompleteShelvesNeverDropOrDuplicatePlants() {
        #expect(ShelfLayout.rows([1, 2, 3, 4, 5], columns: 2) == [[1, 2], [3, 4], [5]])
        #expect(ShelfLayout.rows([Int](), columns: 3).isEmpty)
        #expect(ShelfLayout.rows([1, 2], columns: 0) == [[1], [2]])
    }

    @Test func initialPlacementIsAlphabeticalRatherThanDueOrder() {
        let plants = [plant("ZZ"), plant("Fern"), plant("Aloe")]
        #expect(ShelfOrder().ordered(plants, in: "room").map(\.name) == ["Aloe", "Fern", "ZZ"])
    }

    @Test func savedPlacementSurvivesCareChangesAndAppendsNewPlants() {
        let fern = plant("Fern"), aloe = plant("Aloe"), newPlant = plant("Aardvark")
        let order = ShelfOrder(rooms: ["room": [fern.id, aloe.id]])
        #expect(order.ordered([newPlant, aloe, fern], in: "room").map(\.id) == [fern.id, aloe.id, newPlant.id])
        #expect(order.ordered([fern, aloe], in: "room").map(\.id) == [fern.id, aloe.id])
    }

    @Test func staleAndDuplicateSavedIDsAreSafe() {
        let fern = plant("Fern"), aloe = plant("Aloe")
        let order = ShelfOrder(rooms: ["room": [UUID(), fern.id, fern.id]])
        #expect(order.ordered([aloe, fern], in: "room").map(\.id) == [fern.id, aloe.id])
    }

    @Test func preferencesRoundTripAndKeepRoomsSeparate() throws {
        let fern = plant("Fern"), aloe = plant("Aloe")
        let order = ShelfOrder(rooms: ["one": [fern.id, aloe.id], "two": [aloe.id, fern.id]])
        let restored = ShelfOrder.decode(try JSONEncoder().encode(order))
        #expect(restored.ordered([fern, aloe], in: "one").first?.id == fern.id)
        #expect(restored.ordered([fern, aloe], in: "two").first?.id == aloe.id)
        #expect(ShelfOrder.decode(Data("invalid".utf8)).rooms.isEmpty)
    }

    @Test func draggingAcrossShelvesPreservesEveryOtherPlant() {
        let ids = (0..<6).map { _ in UUID() }
        let moved = ShelfLayout.reordered(ids, moving: ids[0], over: ids[3])
        #expect(moved == [ids[1], ids[2], ids[3], ids[0], ids[4], ids[5]])
        #expect(ShelfLayout.rows(moved, columns: 3)[1].first == ids[0])
        #expect(Set(moved) == Set(ids))
    }

    @Test func draggingBackwardAndInvalidTargetsAreSafe() {
        let ids = (0..<6).map { _ in UUID() }
        #expect(ShelfLayout.reordered(ids, moving: ids[3], over: ids[0]) == [ids[3], ids[0], ids[1], ids[2], ids[4], ids[5]])
        #expect(ShelfLayout.reordered(ids, moving: ids[0], over: ids[0]) == ids)
        #expect(ShelfLayout.reordered(ids, moving: UUID(), over: ids[0]) == ids)
        #expect(ShelfLayout.reordered(ids, moving: ids[0], over: UUID()) == ids)
    }

    @Test func allIconsKeepTheirPotCenteredAndGroundedAtEveryDensity() {
        for icon in PlantIcon.allCases {
            let placement = icon.shelfPlacement
            #expect((0.5...1).contains(placement.potBottomY))
            #expect((0.35...0.65).contains(placement.potCenterX))
            #expect((0.4...1.15).contains(placement.relativeScale))
            for slotWidth in [88.0, 100.0, 160.0, 320.0] {
                let base = ShelfLayout.artworkBaseSize(slotWidth: slotWidth)
                let frame = placement.frame(baseSize: base, slotWidth: slotWidth, baseline: base)
                #expect(abs(frame.x + frame.size * placement.potCenterX - slotWidth / 2) < 0.0001)
                #expect(abs(frame.y + frame.size * placement.potBottomY - base) < 0.0001)
            }
        }
    }

    @Test func potsMatchWithinASizeGroupAndStepUpBetweenGroups() {
        for icon in PlantIcon.allCases {
            let shown = icon.shelfPlacement.displayedPotWidth
            #expect(shown != nil)
            #expect(abs((shown ?? 0) - icon.shelfSize.potWidth) < 0.0001, "\(icon) pot doesn't match its group")
        }
        #expect(ShelfPlantSize.small.potWidth < ShelfPlantSize.medium.potWidth)
        #expect(ShelfPlantSize.medium.potWidth < ShelfPlantSize.large.potWidth)
        #expect(PlantIcon.monstera.shelfSize == .large)
        #expect(PlantIcon.echeveria.shelfSize == .small)
    }

    @Test func pearlsAnchorOnThePotRatherThanHangingStrands() {
        #expect(PlantIcon.stringOfPearls.shelfPlacement.potBottomY < 0.72)
        #expect(PlantIcon.stringOfPearls.shelfPlacement.relativeScale < PlantIcon.monstera.shelfPlacement.relativeScale)
        #expect(PlantIcon.echeveria.shelfPlacement.relativeScale < PlantIcon.monstera.shelfPlacement.relativeScale)
    }

    @Test func wideShelvesGrowLongerNotThicker() {
        #expect(ShelfLayout.imageHeight(width: 358) == 358 / ShelfLayout.shelfAspectRatio)
        #expect(ShelfLayout.imageHeight(width: 1000) == ShelfLayout.imageHeight(width: ShelfLayout.maxThicknessWidth))
    }

    @Test func potContactIsOnTheWoodNearItsFrontEdge() {
        #expect(ShelfLayout.potContactDepth > 0.49)
        #expect(ShelfLayout.potContactDepth < 0.522)
        for width in [288.0, 358.0, 600.0] {
            let displayedFront = ShelfLayout.shelfOffset(width: width)
                + ShelfLayout.imageHeight(width: width) * (0.522 - ShelfLayout.shelfCropTop)
            #expect(displayedFront > 0 && displayedFront < 4)
        }
    }
}
