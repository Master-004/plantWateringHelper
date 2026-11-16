import Foundation
import CoreGraphics
import Testing
import UIKit
@testable import PlantWateringHelper

@Suite("Guide containment")
struct GuideZoomTests {
    @Test func fittedImagePreservesAspectRatio() {
        #expect(GuideZoom.fittedSize(viewport: CGSize(width: 300, height: 400), aspectRatio: 1.5) == CGSize(width: 300, height: 200))
    }
    @Test func fitCannotBePannedAway() {
        for ratio in [CGFloat(0.5), 1, 1.5, 3] {
            #expect(GuideZoom.clamped(CGSize(width: 9999, height: -9999), viewport: CGSize(width: 300, height: 400), aspectRatio: ratio, scale: 1) == .zero)
        }
    }
    @Test func shortAxisStaysCenteredUntilItExceedsViewport() {
        let result = GuideZoom.clamped(CGSize(width: -999, height: 999), viewport: CGSize(width: 300, height: 400), aspectRatio: 1.5, scale: 2)
        #expect(result == CGSize(width: -150, height: 0))
    }
    @Test func zoomingOutReclampsAnOldPan() {
        let viewport = CGSize(width: 300, height: 400)
        let old = GuideZoom.clamped(CGSize(width: 999, height: 999), viewport: viewport, aspectRatio: 1.5, scale: 4)
        #expect(old == CGSize(width: 450, height: 200))
        #expect(GuideZoom.clamped(old, viewport: viewport, aspectRatio: 1.5, scale: 2) == CGSize(width: 150, height: 0))
    }
    @Test func resizingAndEmptyViewportAreSafe() {
        #expect(GuideZoom.fittedSize(viewport: .zero, aspectRatio: 1.5) == .zero)
        #expect(GuideZoom.clamped(CGSize(width: 200, height: -200), viewport: .zero, aspectRatio: 1.5, scale: 4) == .zero)
        #expect(GuideZoom.clamped(CGSize(width: 100, height: -100), viewport: CGSize(width: 800, height: 300), aspectRatio: 1, scale: 2) == CGSize(width: 0, height: -100))
    }
}

@Suite("Daily learning progression")
struct LearningProgressTests {
    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(secondsFromGMT: 0)!
        return value
    }
    private var today: Date { Date(timeIntervalSince1970: 1_800_000_000) }
    @Test func selectionIsStableAndMarkingReadDoesNotReplaceIt() {
        var value = LearningProgress()
        value.select(for: today, calendar: calendar, tipIDs: [3, 1, 2])
        #expect(value.selectedID == 1)
        value.markRead(1)
        value.select(for: today, calendar: calendar, tipIDs: [1, 2, 3])
        #expect(value.selectedID == 1)
        value.select(for: today.addingTimeInterval(86400), calendar: calendar, tipIDs: [1, 2, 3])
        #expect(value.selectedID == 2)
    }
    @Test func readStateSurvivesRelaunchAndAccountsRemainSeparate() throws {
        var first = LearningProgress()
        first.select(for: today, calendar: calendar, tipIDs: [1, 2])
        first.markRead(1)
        let restored = LearningProgress.decode(try JSONEncoder().encode(first))
        #expect(restored == first)
        #expect(LearningProgress.decode(nil).readIDs.isEmpty)
        #expect(LearningProgress.decode(Data("bad data".utf8)).selectedID == nil)
    }
    @Test func allReadStopsRepeatingAndNewLessonsBecomeEligible() {
        var value = LearningProgress()
        value.markRead(1)
        value.select(for: today, calendar: calendar, tipIDs: [1])
        #expect(value.selectedID == nil)
        value.select(for: today, calendar: calendar, tipIDs: [1, 7])
        #expect(value.selectedID == 7)
    }
    @Test func bookmarksPersistAndOldSavesWithoutThemStillLoad() throws {
        var progress = LearningProgress()
        progress.toggleSaved(4)
        progress.markRead(1)
        let decoded = LearningProgress.decode(try JSONEncoder().encode(progress))
        #expect(decoded.savedIDs == [4])
        // Data written before bookmarks existed has no savedIDs key; read history must survive.
        let old = Data(#"{"readIDs":[1,2],"day":"1-2026-11-15","selectedID":3}"#.utf8)
        let legacy = LearningProgress.decode(old)
        #expect(legacy.readIDs == [1, 2])
        #expect(legacy.savedIDs.isEmpty)
        #expect(legacy.selectedID == 3)
        // Next unread wraps around and skips read lessons.
        #expect(legacy.nextUnread(after: 3, tipIDs: [1, 2, 3, 4]) == 4)
        #expect(legacy.nextUnread(after: 4, tipIDs: [1, 2, 3, 4]) == 3)
    }
    @Test func nextUnreadAndRemovedContentAreHandled() {
        var value = LearningProgress()
        value.select(for: today, calendar: calendar, tipIDs: [1, 2, 3])
        value.markRead(1)
        value.next(tipIDs: [1, 2, 3])
        #expect(value.selectedID == 2)
        value.select(for: today, calendar: calendar, tipIDs: [1, 3])
        #expect(value.selectedID == 3)
        value.select(for: today, calendar: calendar, tipIDs: [])
        #expect(value.selectedID == nil)
        value.markUnread(1)
        #expect(!value.readIDs.contains(1))
    }
}

@Suite("Room categories and recovered content")
struct PresentationContentTests {
    @Test func legacyRoomsDecodeAndFutureKindsPreserveIdentity() throws {
        let id = UUID()
        let old = Data("{\"id\":\"\(id)\",\"name\":\"Sunny corner\"}".utf8)
        let room = try JSONDecoder().decode(Room.self, from: old)
        #expect(room.kind == nil)
        #expect(room.name == "Sunny corner")
        var future = room
        future.kind = "greenhouse_future"
        let decoded = try JSONDecoder().decode(Room.self, from: JSONEncoder().encode(future))
        #expect(decoded.kind == "greenhouse_future")
        #expect(decoded.roomKind == nil)
        #expect(decoded.id == room.id)
        #expect(!decoded.symbol.isEmpty)
    }
    @Test func roomTypesNameAndNumberRoomsWithoutGuessing() {
        // Older rooms match only by exact type name (optionally numbered); anything else has no type.
        #expect(RoomKind.matching(name: "living room") == .livingRoom)
        #expect(RoomKind.matching(name: "Bedroom 2") == .bedroom)
        #expect(RoomKind.matching(name: "Sunny corner") == nil)
        #expect(RoomKind.matching(name: "Bedroom upstairs") == nil)

        let rooms = [Room(id: UUID(), name: "Bedroom"), Room(id: UUID(), name: "Bedroom 2")]
        #expect(RoomKind.kitchen.nextName(among: rooms) == "Kitchen")
        #expect(RoomKind.bedroom.nextName(among: rooms) == "Bedroom 3")
        // Editing a room never counts its own name as taken.
        #expect(RoomKind.bedroom.nextName(among: rooms, excluding: rooms[0].id) == "Bedroom")
    }
    @Test func careProblemsAreCompleteAndNeverClaimADiagnosis() {
        let problems = CareProblem.loadBundled()
        #expect(problems.count == 7)
        #expect(Set(problems.map(\.id)).count == problems.count)
        let banned = ["this means", "caused by", "is caused", "definitely", "diagnos"]
        for problem in problems {
            #expect(problem.canBeLinkedTo.count >= 2, "\(problem.id) needs several possible links")
            #expect(!problem.whatYouSee.isEmpty && !problem.whatToCheck.isEmpty && !problem.caution.isEmpty)
            #expect(UIImage(systemName: problem.symbol) != nil, "\(problem.id) symbol missing")
            let text = ([problem.summary, problem.caution] + problem.whatYouSee + problem.canBeLinkedTo + problem.whatToCheck)
                .joined(separator: " ").lowercased()
            for phrase in banned { #expect(!text.contains(phrase), "\(problem.id) says \(phrase)") }
        }
    }
    @Test func recoveredPestsAndSharedCareHaveCompleteMappings() {
        let pests = PestStudy.loadBundled()
        #expect(pests.count == 6)
        #expect(Set(pests.map(\.id)).count == 6)
        #expect(pests.allSatisfy { !$0.whatToCheck.isEmpty && !$0.caution.isEmpty && !$0.plateDescription.isEmpty })
        // Every lesson has a picture, and each named picture is in the asset catalog.
        let tips = Tip.loadBundled()
        #expect(tips.allSatisfy { $0.illustrationName != nil })
        for name in Set(tips.compactMap(\.illustrationName)) {
            #expect(UIImage(named: name) != nil, "\(name) missing from the asset catalog")
        }
        for problem in CareProblem.loadBundled() {
            if let name = problem.imageName { #expect(UIImage(named: name) != nil, "\(name) missing") }
        }
    }
}
