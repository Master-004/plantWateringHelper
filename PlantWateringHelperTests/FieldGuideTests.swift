import Foundation
import Testing
import UIKit
@testable import PlantWateringHelper

/// Checks the Botanical Field Guide data against its art (the pack's "definition of done").
@Suite("Botanical Field Guide data")
struct FieldGuideTests {
    let guide = FieldGuide.shared

    @Test func hasAll24SpeciesWithUniqueIDs() {
        #expect(guide.species.count == 24)
        #expect(Set(guide.species.map(\.id)).count == 24)
    }

    @Test func everyPlateImageExistsAndMatchesItsRecordedSize() throws {
        for species in guide.species {
            let image = try #require(UIImage(named: species.imageName), "Missing plate for \(species.id)")
            let pixels = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
            #expect(Int(pixels.width) == species.pixelWidth, "\(species.id) width")
            #expect(Int(pixels.height) == species.pixelHeight, "\(species.id) height")
        }
    }

    @Test func everyPlantIconHasAGuideEntryAndViceVersa() {
        for icon in PlantIcon.allCases {
            #expect(guide.species(for: icon) != nil, "No guide species for icon \(icon.rawValue)")
        }
        for species in guide.species {
            #expect(species.plantIcon != nil, "No app icon for \(species.id)")
        }
    }

    @Test func everySpeciesHasFourLessonsInOrder() {
        for species in guide.species {
            #expect(guide.lessons(for: species.id).map(\.kind) == LessonKind.allCases, "\(species.id)")
        }
    }

    @Test func lessonsWithoutTextAreShownAsComingSoon() {
        // The fallback remains available if a future text lesson is missing.
        let lesson = guide.lesson(.water, for: "monstera")
        #expect(lesson.body == nil ? lesson.isPlaceholder : !lesson.isPlaceholder)
        #expect(GuideLesson.placeholder(.light).isPlaceholder)
        #expect(GuideLesson.placeholder(.light).displayTitle == "Light")
    }

    @Test func careLessonsAreCompleteAndIdentificationUsesThePlate() {
        for species in guide.species {
            let care = guide.careLessons(for: species.id)
            #expect(care.map(\.kind) == [.light, .water, .observe])
            for kind in [LessonKind.light, .water] {
                let lesson = guide.lesson(kind, for: species.id)
                #expect(!lesson.isPlaceholder, "\(species.id)/\(kind)")
                #expect((lesson.body ?? "").count > 150)
                #expect(!(lesson.sources ?? []).isEmpty)
                #expect((lesson.sources ?? []).allSatisfy { $0.url.scheme == "https" })
            }
            // No duplicate Identify essay: the plate and labels make this route ready.
            let identify = guide.lesson(.identify, for: species.id)
            #expect(identify.isPlaceholder)
            #expect(guide.isReady(identify, for: species.id))
            #expect(guide.isReady(guide.lesson(.observe, for: species.id), for: species.id))
            #expect(!(guide.lesson(.observe, for: species.id).sources ?? []).isEmpty)
        }
    }

    @Test func orchidChecksDoNotPrescribeWaterBasedOnlyOnRootColour() throws {
        let health = try #require(guide.health(for: "moth-orchid"))
        let silverRoots = try #require(health.conditions.first { $0.id == "silver-roots" })
        let checks = silverRoots.whatToCheck.joined(separator: " ")
        #expect(checks.contains("next needed watering"))
        #expect(checks.contains("bark or moss"))
        #expect(!checks.contains("Water and watch"))
        let water = try #require(guide.lesson(.water, for: "moth-orchid").body)
        #expect(water.localizedCaseInsensitiveContains("nearly dry"))
    }

    @Test func everySpeciesHasThreeToSixDraftLabels() {
        for species in guide.species {
            guard let anatomy = guide.anatomy(for: species.id) else {
                Issue.record("\(species.id) has no anatomy labels"); continue
            }
            #expect((3...6).contains(anatomy.parts.count), "\(species.id) has \(anatomy.parts.count) labels")
            #expect(anatomy.verified == false, "\(species.id) should stay unverified until reviewed")
            #expect(anatomy.parts.allSatisfy { !$0.isVerified }, "\(species.id) has a part marked verified")
        }
    }

    @Test func labelsNameStructuresNotPatterns() {
        // Handoff rule: "variegation" etc. is an appearance, not an anatomical part.
        let patterns = ["variegation", "banding", "spots", "stripe pattern"]
        for species in guide.species {
            for part in guide.anatomy(for: species.id)?.parts ?? [] {
                #expect(!patterns.contains { part.label.localizedCaseInsensitiveContains($0) },
                        "\(species.id)/\(part.id) labels a pattern")
            }
        }
    }

    @Test func plantSpecificTermsFollowTheGuidance() throws {
        func labels(_ id: String) throws -> [String] { try #require(guide.anatomy(for: id)).parts.map(\.label) }
        // Cacti: areoles and spines/glochids; pads are stems, never "leaf".
        #expect(try labels("bunny-ear-cactus").contains("Areole"))
        #expect(try labels("bunny-ear-cactus").contains("Glochids"))
        #expect(try !labels("bunny-ear-cactus").contains { $0.localizedCaseInsensitiveContains("leaf") })
        #expect(try labels("golden-barrel-cactus").contains("Areole"))
        // Anthurium, like Peace Lily: spathe + spadix, never "petal".
        #expect(try labels("anthurium").contains("Spathe"))
        #expect(try labels("anthurium").contains("Spadix"))
        #expect(try !labels("anthurium").contains { $0.localizedCaseInsensitiveContains("petal") })
        // String of Pearls: the pearls are leaves.
        #expect(try labels("string-of-pearls").contains { $0.localizedCaseInsensitiveContains("leaf") })
        // ZZ: no marker on the hidden rhizome.
        #expect(try !labels("zz-plant").contains { $0.localizedCaseInsensitiveContains("rhizome") })
        // Orchid: spike and aerial roots are separate labels.
        #expect(try labels("moth-orchid").contains("Flower spike"))
        #expect(try labels("moth-orchid").contains("Aerial root"))
    }

    @Test func noTipTellsPeopleToTouchGlochids() throws {
        let glochids = try #require(guide.anatomy(for: "bunny-ear-cactus")?.parts.first { $0.id == "glochids" })
        let tip = try #require(glochids.observationTip)
        #expect(tip.localizedCaseInsensitiveContains("don't touch"))
    }

    @Test func anatomyCoordinatesAreInsideTheImageAndIDsAreUnique() throws {
        for species in guide.species {
            guard let anatomy = guide.anatomy(for: species.id) else { continue }
            #expect(Set(anatomy.parts.map(\.id)).count == anatomy.parts.count, "\(species.id) duplicate part ids")
            for part in anatomy.parts {
                for value in [part.x, part.y, part.badgePoint.x, part.badgePoint.y] {
                    #expect((0.02...0.98).contains(value), "\(species.id)/\(part.id) is off the plate edge")
                }
                #expect(!part.label.isEmpty && !part.explanation.isEmpty, "\(species.id)/\(part.id) has no text")
            }
        }
    }

    @Test func smallStructuresUseLeaderLines() {
        // A badge drawn on a thin part (midrib, petiole, node…) hides the very thing it names.
        // Only large surfaces may carry their badge directly.
        let largeSurfaces: Set<String> = ["leaf-blade", "leaf", "leaflet", "pad", "spathe", "petal",
                                          "leaf-underside", "juvenile-leaf", "compound-leaf", "new-pads",
                                          "leaf-skin", "inner-gel", "plantlet", "rib", "fenestrations"]
        for species in guide.species {
            for part in guide.anatomy(for: species.id)?.parts ?? [] where !largeSurfaces.contains(part.id) {
                #expect(part.hasLeader, "\(species.id)/\(part.id) needs a badge beside it with a leader line")
            }
        }
    }

    @Test func peaceLilyUsesCorrectFlowerTerms() throws {
        // The pack warns against calling the white spathe a petal.
        let parts = try #require(guide.anatomy(for: "peace-lily")).parts
        #expect(parts.contains { $0.label == "Spathe" })
        #expect(parts.contains { $0.label == "Spadix" })
        #expect(!parts.contains { $0.label.localizedCaseInsensitiveContains("petal") })
    }
}

/// Checks the plant-health lessons against the art pack's manifest and the editorial rules:
/// observable signs, several possible causes, concrete checks, and never a single diagnosis.
@Suite("Care at a glance")
struct CareAtAGlanceTests {
    private let guide = FieldGuide.shared

    @Test func everySpeciesHasAValidSummary() {
        for species in guide.species {
            let care = guide.care(for: species.id)
            #expect(care != nil, "\(species.id) has no at-a-glance summary")
            guard let care else { continue }
            let range = care.light.range
            #expect(care.light.ideal.count == 2 && range.lowerBound >= 0 && range.upperBound <= 3, "\(species.id) light range")
            if let tolerated = care.light.tolerates {
                #expect(tolerated < range.lowerBound, "\(species.id) tolerated light should sit below its ideal range")
            }
            for text in [care.light.bestSpot, care.light.avoid, care.water.check, care.water.holdOff] {
                #expect(!text.isEmpty && text.count <= 80, "\(species.id): keep glance lines short")
            }
            #expect(care.reviewStatus == "draft", "Summaries stay draft until botanical review")
        }
    }

    @Test func summariesMatchWhatTheLessonsSay() {
        // Spot checks against the sourced lessons.
        #expect(guide.care(for: "golden-barrel-cactus")?.water.style == .dryOut)
        #expect(guide.care(for: "golden-barrel-cactus")?.light.range.contains(3) == true)
        #expect(guide.care(for: "calathea")?.water.style == .keepMoist)
        #expect(guide.care(for: "calathea")?.light.range.contains(3) == false)
        #expect(guide.care(for: "monstera")?.light.summary == "Bright indirect")
        #expect(guide.care(for: "snake-plant")?.light.summary == "Bright indirect to direct sun")
    }
}

@Suite("Plant health lessons")
struct PlantHealthTests {
    let guide = FieldGuide.shared

    struct Manifest: Decodable {
        struct Asset: Decodable { let id: String; let file: String; let width: Int; let height: Int; let observedConditions: [String] }
        let assets: [Asset]
    }

    /// The pack's manifest, read from the repo (it ships with the source, not the app).
    func manifest() throws -> Manifest {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("art-source/field-guide/health/plant_health_24_swiftui_handoff/manifest.json")
        return try JSONDecoder().decode(Manifest.self, from: Data(contentsOf: url))
    }

    /// App species id → pack id (only Pothos differs).
    func packID(for speciesID: String) -> String { speciesID == "pothos" ? "golden-pothos" : speciesID }

    @Test func all24SpeciesMapToTheirOwnHealthPlate() throws {
        let assets = try manifest().assets
        #expect(assets.count == 24)
        for species in guide.species {
            let health = try #require(guide.health(for: species.id), "\(species.id) has no health lesson")
            let asset = try #require(assets.first { $0.id == packID(for: species.id) }, "\(species.id) missing from manifest")
            #expect(health.imageName == "\(asset.id)-health", "\(species.id) points at the wrong plate")
            #expect(asset.file == "images/\(health.imageName).png")
            #expect(health.pixelWidth == asset.width && health.pixelHeight == asset.height, "\(species.id) size differs from manifest")
            let image = try #require(UIImage(named: health.imageName), "Missing asset \(health.imageName)")
            #expect(Int(image.size.width * image.scale) == asset.width, "\(health.imageName) width")
            #expect(Int(image.size.height * image.scale) == asset.height, "\(health.imageName) height")
            // Every manifest condition has a card; extra cards cover panels the manifest doesn't list.
            let covered = Set(health.conditions.compactMap(\.manifestCondition))
            #expect(covered == Set(asset.observedConditions), "\(species.id) cards don't cover the manifest's conditions")
        }
        #expect(guide.health(for: "pothos")?.imageName == "golden-pothos-health")
    }

    @Test func everySymptomHasSeveralCausesAndSomethingToCheck() {
        for species in guide.species {
            guard let health = guide.health(for: species.id) else { continue }
            #expect(health.conditions.first?.kind == .reference, "\(species.id) should start with a healthy reference")
            #expect(health.conditions.filter { $0.kind == .reference }.count == 1)
            for c in health.conditions where c.kind == .concern {
                #expect(c.possibleCauses.count >= 2, "\(species.id)/\(c.id) needs more than one possible cause")
                #expect(!c.whatToCheck.isEmpty, "\(species.id)/\(c.id) needs something to check")
                #expect(!c.whatYouSee.isEmpty)
            }
            #expect(!health.normalVariation.isEmpty, "\(species.id) needs a 'normal for this plant' note")
            #expect(!health.plateDescription.isEmpty, "\(species.id) needs a VoiceOver description")
            #expect(!health.verified && health.conditions.allSatisfy { $0.reviewStatus == "draft" })
        }
    }

    @Test func noCardClaimsADiagnosis() {
        let banned = ["this means", "means your", "caused by", "is caused", "definitely", "proves", "diagnos", "always means", "is a sign of"]
        for species in guide.species {
            guard let health = guide.health(for: species.id) else { continue }
            let texts = health.normalVariation + health.conditions.flatMap {
                [$0.label, $0.whatYouSee, $0.normalVariation ?? ""] + $0.possibleCauses + $0.whatToCheck
            }
            for text in texts {
                for phrase in banned {
                    #expect(!text.localizedCaseInsensitiveContains(phrase), "\(species.id): \"\(text)\" uses \"\(phrase)\"")
                }
            }
        }
    }

    @Test func variegatedPlantsSayTheirPatternIsNormal() throws {
        for id in ["pothos", "snake-plant", "dracaena", "chinese-evergreen", "calathea", "polka-dot-plant", "spider-plant"] {
            let notes = try #require(guide.health(for: id)).normalVariation.joined(separator: " ")
            #expect(notes.localizedCaseInsensitiveContains("normal"), "\(id) should call its pattern normal")
        }
        let orchid = try #require(guide.health(for: "moth-orchid")).normalVariation.joined(separator: " ")
        #expect(orchid.localizedCaseInsensitiveContains("silver"), "Healthy silvery orchid roots must be called normal")
    }

    @Test func markersAreOnThePlateAndNumberedLikeTheChips() {
        for species in guide.species {
            guard let health = guide.health(for: species.id) else { continue }
            // Shown conditions come first, so marker N and chip N are the same condition.
            let shown = health.conditions.map(\.isShownOnPlate)
            #expect(shown == shown.sorted { $0 && !$1 }, "\(species.id): unshown conditions must come last")
            for c in health.conditions where c.isShownOnPlate {
                #expect(c.badgeX != nil && c.badgeY != nil, "\(species.id)/\(c.id) needs a leader-line badge")
                for v in [c.x!, c.y!, c.marker.badgePoint.x, c.marker.badgePoint.y] {
                    #expect((0.02...0.98).contains(v), "\(species.id)/\(c.id) is off the plate edge")
                }
            }
            #expect(Set(health.conditions.map(\.id)).count == health.conditions.count)
        }
    }

    @Test func healthLessonCountsAsReady() {
        #expect(guide.isReady(guide.lesson(.observe, for: "monstera"), for: "monstera"))
        #expect(!guide.isReady(guide.lesson(.water, for: "monstera"), for: "monstera") || guide.lesson(.water, for: "monstera").body != nil)
    }
}
