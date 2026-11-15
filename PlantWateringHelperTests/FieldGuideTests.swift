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
        // Content is supplied separately; until then every lesson must read as a placeholder,
        // never as empty "finished" content.
        let lesson = guide.lesson(.water, for: "monstera")
        #expect(lesson.body == nil ? lesson.isPlaceholder : !lesson.isPlaceholder)
        #expect(GuideLesson.placeholder(.light).isPlaceholder)
        #expect(GuideLesson.placeholder(.light).displayTitle == "Light")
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

    @Test func peaceLilyUsesCorrectFlowerTerms() throws {
        // The pack warns against calling the white spathe a petal.
        let parts = try #require(guide.anatomy(for: "peace-lily")).parts
        #expect(parts.contains { $0.label == "Spathe" })
        #expect(parts.contains { $0.label == "Spadix" })
        #expect(!parts.contains { $0.label.localizedCaseInsensitiveContains("petal") })
    }
}
