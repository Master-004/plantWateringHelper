import Foundation
import Testing
@testable import PlantWateringHelper

private enum SaveFailure: Error { case offline }

@Suite("Queued save recovery")
@MainActor
struct WriteQueueTests {
    @Test func reconciliationWaitsForLaterSuccessfulWrites() async {
        let queue = WriteQueue()
        var server = [String]()
        var visible = ["failed", "saved"]
        var failures = 0
        queue.enqueue(operation: { throw SaveFailure.offline }, onFailure: { _ in failures += 1 }, reconcile: {
            Issue.record("Reconciled before the second queued write")
            return true
        })
        queue.enqueue(operation: { server.append("saved") }, onFailure: { _ in Issue.record("Unexpected failure") }, reconcile: {
            visible = server
            return true
        })
        await queue.waitUntilFinished()
        #expect(visible == ["saved"])
        #expect(failures == 1)
        #expect(queue.pending == 0)
    }

    @Test func editDuringReconciliationTriggersAnotherReconciliation() async {
        let queue = WriteQueue()
        var server = [String]()
        var visible = [String]()
        queue.enqueue(operation: { throw SaveFailure.offline }, onFailure: { _ in }, reconcile: {
            let revision = queue.revision
            queue.enqueue(operation: { server.append("later") }, onFailure: { _ in }, reconcile: {
                visible = server
                return true
            })
            #expect(queue.revision != revision)
            return false // the in-flight snapshot is stale and must not be applied
        })
        await queue.waitUntilFinished()
        await queue.waitUntilFinished()
        #expect(visible == ["later"])
    }

    @Test func failedRefreshIsRetriedAfterNextWrite() async {
        let queue = WriteQueue()
        var refreshes = 0
        queue.enqueue(operation: { throw SaveFailure.offline }, onFailure: { _ in }, reconcile: {
            refreshes += 1
            return false
        })
        await queue.waitUntilFinished()
        queue.enqueue(operation: {}, onFailure: { _ in }, reconcile: {
            refreshes += 1
            return true
        })
        await queue.waitUntilFinished()
        #expect(refreshes == 2)
    }
}

@Suite("Photo replacement")
struct PhotoReplacementTests {
    @Test func referenceFailurePreservesOldObject() async {
        var removed = [String]()
        do {
            try await PhotoReplacement.save(newPath: "new", oldPath: "old", upload: {},
                setReference: { throw SaveFailure.offline }, remove: { removed.append($0) })
            Issue.record("Expected reference failure")
        } catch {}
        #expect(removed.isEmpty)
    }

    @Test func oldObjectIsRemovedOnlyAfterReferenceCommits() async throws {
        var events = [String]()
        try await PhotoReplacement.save(newPath: "new", oldPath: "old",
            upload: { events.append("upload") }, setReference: { events.append("commit") },
            remove: { events.append("remove \($0)") })
        #expect(events == ["upload", "commit", "remove old"])
    }

    @Test func uploadFailureDoesNotChangeReference() async {
        var committed = false
        var removed = [String]()
        do {
            try await PhotoReplacement.save(newPath: "new", oldPath: "old",
                upload: { throw SaveFailure.offline }, setReference: { committed = true },
                remove: { removed.append($0) })
            Issue.record("Expected upload failure")
        } catch {}
        #expect(!committed)
        #expect(removed == ["new"])
    }
}

@Suite("Plant identity and input validation")
struct ValidationTests {
    private func plant(name: String, species: String? = nil, icon: PlantIcon) -> Plant {
        Plant(id: UUID(), roomID: nil, name: name, species: species, lightNeed: nil,
              wateringIntervalDays: 7, notes: nil, photoPath: nil, icon: icon, createdAt: .now)
    }

    @Test func decorativeIconsCannotSelectUnrelatedGuides() {
        let guide = FieldGuide.shared
        #expect(guide.species(for: plant(name: "Fern", species: "Boston fern", icon: .parlorPalm)) == nil)
        #expect(guide.species(for: plant(name: "Pilea", species: "Pilea peperomioides", icon: .moneyTree)) == nil)
        #expect(guide.species(for: plant(name: "Basil", icon: .philodendron)) == nil)
        #expect(guide.species(for: plant(name: "Monstera", icon: .pothos))?.id == "monstera")
        #expect(guide.species(for: plant(name: "Pothos", species: "Boston fern", icon: .pothos)) == nil)
    }

    @Test func exactCommonAndScientificNamesMatch() {
        let guide = FieldGuide.shared
        #expect(guide.species(for: plant(name: "Kitchen", species: " Monstera deliciosa ", icon: .pothos))?.id == "monstera")
        #expect(guide.species(for: plant(name: "Golden pothos", icon: .snakePlant))?.id == "pothos")
        #expect(guide.species(for: plant(name: "zz plant", icon: .monstera))?.id == "zz-plant")
        #expect(guide.species(for: plant(name: "Money plant", icon: .moneyTree)) == nil)
    }

    @Test func everyPickerSpeciesRoundTripsThroughTheSavedField() {
        let guide = FieldGuide.shared
        for chosen in guide.species {
            #expect(chosen.scientificName.unicodeScalars.count <= 60)
            #expect(guide.species(matchingName: chosen.scientificName)?.id == chosen.id)
            let saved = plant(name: "My plant", species: chosen.scientificName, icon: .pothos)
            #expect(guide.species(for: saved)?.id == chosen.id)
        }
    }

    @Test func databaseLimitsRejectInsteadOfTruncating() {
        #expect(FormValidation.plant(name: String(repeating: "a", count: 40), species: "", notes: "") == nil)
        #expect(FormValidation.plant(name: String(repeating: "a", count: 41), species: "", notes: "") != nil)
        #expect(FormValidation.plant(name: "Plant", species: String(repeating: "a", count: 61), notes: "") != nil)
        #expect(FormValidation.plant(name: "Plant", species: "", notes: String(repeating: "a", count: 1001)) != nil)
        #expect(FormValidation.field(String(repeating: "a", count: 281), label: "Note", maximum: 280) != nil)
        #expect(FormValidation.field(String(repeating: "e\u{301}", count: 21), label: "Name", maximum: 40) != nil)
    }

    @Test func roomNamesAreTrimmedAndUniqueOnAddAndRename() {
        let room = Room(id: UUID(), name: "Kitchen")
        #expect(FormValidation.room(" kitchen ", rooms: [room]) != nil)
        #expect(FormValidation.room("Kitchen", rooms: [room], excluding: room.id) == nil)
        #expect(FormValidation.room("\n ", rooms: []) != nil)
        #expect(FormValidation.room(String(repeating: "a", count: 41), rooms: []) != nil)
    }

    @Test func cactusChecksAvoidDirectTouchAndLeafTerminology() throws {
        for id in ["bunny-ear-cactus", "golden-barrel-cactus"] {
            let health = try #require(FieldGuide.shared.health(for: id))
            for condition in health.conditions {
                let checks = condition.whatToCheck.joined(separator: " ").lowercased()
                #expect(!checks.contains("squeeze"))
                #expect(!checks.contains("feel the tissue"))
                #expect(!checks.contains("leaves still wrinkle"))
            }
        }
    }
}


@Suite("Plant requests")
@MainActor
struct PlantRequestTests {
    @Test func validationMatchesTheDatabaseLimits() {
        #expect(FormValidation.plantRequest(commonName: "  ", scientificName: "", notes: "") != nil)
        #expect(FormValidation.plantRequest(commonName: "Bird of paradise", scientificName: "", notes: "") == nil)
        #expect(FormValidation.plantRequest(commonName: String(repeating: "a", count: 121), scientificName: "", notes: "") != nil)
        #expect(FormValidation.plantRequest(commonName: "Fern", scientificName: String(repeating: "b", count: 161), notes: "") != nil)
        #expect(FormValidation.plantRequest(commonName: "Fern", scientificName: "", notes: String(repeating: "c", count: 1001)) != nil)
    }

    @Test func resendingTheSameDraftDoesNotDuplicateIt() async throws {
        let store = PlantStore(isSignedIn: true)   // demo: no backend
        let draft = PlantRequest(id: UUID(), commonName: "  Bird of paradise ", scientificName: " ", notes: nil)
        try await store.submitPlantRequest(draft)
        try await store.submitPlantRequest(draft)
        #expect(store.plantRequests.count == 1)
        #expect(store.plantRequests[0].commonName == "Bird of paradise")
        #expect(store.plantRequests[0].scientificName == nil)
        #expect(store.plantRequests[0].status == .submitted)
    }

    @Test func unknownFutureStatusesStillDecode() throws {
        let data = Data(#""archived_later""#.utf8)
        #expect(try JSONDecoder().decode(PlantRequest.Status.self, from: data) == .unknown)
    }
}
