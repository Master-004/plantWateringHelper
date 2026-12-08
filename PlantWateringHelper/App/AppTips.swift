import SwiftUI
import TipKit

// Just-in-time help (docs/3-features/JUST_IN_TIME_HELP_PLAN.md, GLOSSARY: Tip). Each tip appears next to
// the control it explains the first time it matters, and goes away for good once dismissed or
// once the person does the thing it teaches. No up-front tutorial.

enum AppTips {
    private static let resetKey = "tips.resetOnNextLaunch"

    /// Call once at launch. `-resetTips` starts fresh; `-hideTips` (UI tests) shows none.
    static func configure() {
        if DemoLaunch.has("-resetTips") || UserDefaults.standard.bool(forKey: resetKey) {
            try? Tips.resetDatastore()
            UserDefaults.standard.removeObject(forKey: resetKey)
            resetLocalHints()
        }
        if hidden { Tips.hideAllTipsForTesting() }
        try? Tips.configure([.displayFrequency(.immediate), .datastoreLocation(.applicationDefault)])
    }

    /// UI tests launch with tips (and the reminders card) hidden so nothing covers what they tap.
    static var hidden: Bool { DemoLaunch.has("-hideTips") }

    /// Settings → Show tips again. Retired hints come back now; tips return on next launch
    /// (TipKit can only reset its store before it's configured).
    static func showAgain() {
        UserDefaults.standard.set(true, forKey: resetKey)
        resetLocalHints()
    }

    /// House's "Get a nudge to check the soil" card, once "Not now" is tapped.
    static let remindersCardDismissedKey = "remindersCard.dismissed"

    private static func resetLocalHints() {
        Learned.resetAll()
        UserDefaults.standard.removeObject(forKey: remindersCardDismissedKey)
    }
}

/// What the person has already done, so permanent hint text can retire. Local to the device.
enum Learned: String, CaseIterable {
    case postpone, rearrange, historyEdit

    var key: String { "learned.\(rawValue)" }
    func mark() { UserDefaults.standard.set(true, forKey: key) }
    static func resetAll() { allCases.forEach { UserDefaults.standard.removeObject(forKey: $0.key) } }
}

// MARK: - The tips

/// 1. On House's Check soil heading: check before watering, postpone if damp.
/// Only when a plant is due (there's something to swipe), and only once the reminders card is
/// gone, so one helper shows at a time.
struct CheckSoilTip: TipKit.Tip {
    @Parameter static var remindersCardShowing: Bool = false
    @Parameter static var hasDuePlants: Bool = false
    var rules: [Rule] {
        [#Rule(Self.$remindersCardShowing) { $0 == false },
         #Rule(Self.$hasDuePlants) { $0 == true }]
    }

    var title: Text { Text("Check the soil first") }
    var message: Text? { Text("Still damp? Swipe left on the plant to postpone it instead of watering.") }
    var image: Image? { Image(systemName: "hand.point.down") }
}

/// 2. On a room's Edit button: shelves can be rearranged.
struct RearrangeTip: TipKit.Tip {
    var title: Text { Text("Arrange your shelves") }
    var message: Text? { Text("Touch and hold a plant, or tap Edit, to move your plants around.") }
    var image: Image? { Image(systemName: "hand.draw") }
}

/// 3. On a plant's Field guide row: what this plant likes.
struct GuideTip: TipKit.Tip {
    var title: Text { Text("Learn what this plant likes") }
    var message: Text? { Text("Light, watering and health signs, from its field guide.") }
    var image: Image? { Image(systemName: "book") }
}

// (No popover on the field guide plate: it fills the screen, and the panel under it already
// says "Tap a numbered marker…" until a part is chosen.)

/// 4. On the Care history heading: entries can be fixed.
struct HistoryTip: TipKit.Tip {
    var title: Text { Text("Fix a watering") }
    var message: Text? { Text("Tap ••• or swipe left on an entry to change its date or delete it.") }
    var image: Image? { Image(systemName: "ellipsis.circle") }
}
