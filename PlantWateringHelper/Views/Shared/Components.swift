import SwiftUI

enum Palette {
    static let forest = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.56, green: 0.72, blue: 0.58, alpha: 1)
            : UIColor(red: 0.24, green: 0.40, blue: 0.29, alpha: 1)
    })
    /// Warm oak accents complement the green used for actions and care status.
    static let oak = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.84, green: 0.65, blue: 0.44, alpha: 1)
            : UIColor(red: 0.55, green: 0.34, blue: 0.17, alpha: 1)
    })
    static let oakWash = oak.opacity(0.10)
    /// Text and icons on a filled forest button: white on the dark green (light mode), deep green
    /// on the pale green (dark mode), so both pass 4.5:1.
    static let onForest = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.07, green: 0.14, blue: 0.09, alpha: 1)
            : .white
    })
    /// "2 days late": a deep amber that passes 4.5:1 on white cards (system orange is 2.2:1).
    static let late = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? .systemOrange
            : UIColor(red: 0.66, green: 0.33, blue: 0.0, alpha: 1)
    })
    /// Page background: warm cream (light) / warm near-black (dark). Cards stay on the system
    /// card color so rows and custom cards match.
    static let cream = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.075, green: 0.068, blue: 0.060, alpha: 1)
            : UIColor(red: 0.961, green: 0.941, blue: 0.906, alpha: 1)
    })
    /// Used only for "watered" (history and calendar), so water reads as water everywhere.
    static let water = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.52, green: 0.73, blue: 0.90, alpha: 1)
            : UIColor(red: 0.24, green: 0.50, blue: 0.72, alpha: 1)
    })

    static let tints: [Color] = [
        Color(red: 0.81, green: 0.91, blue: 0.84),
        Color(red: 0.90, green: 0.88, blue: 0.78),
        Color(red: 0.83, green: 0.89, blue: 0.93),
        Color(red: 0.92, green: 0.84, blue: 0.81),
    ]

    static func tint(_ index: Int) -> Color { tints[abs(index) % tints.count] }
}

/// A plant's picture: its photo if it has one, otherwise its Plant Icon on a soft tinted circle.
struct PlantThumb: View {
    @Environment(PlantStore.self) private var store
    let plant: Plant
    var size: CGFloat = 38

    var body: some View {
        if let photo = store.photos[plant.id] {
            PlantPhotoView(image: photo, size: size)
        } else {
            PlantIconView(icon: plant.icon, tint: plant.tint, size: size)
        }
    }
}

/// A plant photo cropped to a circle (shown instead of the icon when there is one).
struct PlantPhotoView: View {
    let image: UIImage
    var size: CGFloat = 38

    var body: some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(.black.opacity(0.06)))
            .accessibilityHidden(true)
    }
}

/// The illustration on a tinted circle. The pot sits a little below centre so it reads as "standing".
struct PlantIconView: View {
    let icon: PlantIcon?
    var tint: Int = 0
    var size: CGFloat = 38

    var body: some View {
        Circle()
            .fill(Palette.tint(tint))
            .frame(width: size, height: size)
            .overlay {
                if let icon {
                    Image(icon.assetName)
                        .resizable()
                        .scaledToFit()
                        .frame(width: size * 1.02, height: size * 1.02)
                        .offset(y: -size * 0.04)
                } else {
                    Image(systemName: "leaf.fill")
                        .font(.system(size: size * 0.45))
                        .foregroundStyle(Color.accentColor)
                }
            }
            .accessibilityHidden(true)
    }
}

enum DueStatus {
    case late(Int), today, inDays(Int)

    init(daysUntilDue days: Int) {
        if days < 0 { self = .late(-days) } else if days == 0 { self = .today } else { self = .inDays(days) }
    }

    var text: String {
        switch self {
        case .late(1): "1 day late"
        case .late(let n): "\(n) days late"
        case .today: "Due today"
        case .inDays(1): "Tomorrow"
        case .inDays(let n): "In \(n) days"
        }
    }

    var color: Color {
        switch self {
        case .late: Palette.late
        case .today: .accentColor
        case .inDays: .secondary
        }
    }
}

/// A plant row used in Room lists: thumb, name, due status.
struct PlantRow: View {
    @Environment(PlantStore.self) private var store
    let plant: Plant

    var body: some View {
        let status = DueStatus(daysUntilDue: store.daysUntilDue(plant))
        HStack(spacing: 12) {
            PlantThumb(plant: plant)
            VStack(alignment: .leading, spacing: 2) {
                Text(plant.name).font(.body.weight(.semibold))
                Text(status.text)
                    .font(.caption)
                    .foregroundStyle(status.color)
            }
        }
        .padding(.vertical, 2)
    }
}

extension Date {
    var shortDay: String { formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()) }
}

extension View {
    /// The app-wide cream page background behind Lists, Forms and ScrollViews (see Palette).
    func botanicalBackground() -> some View {
        scrollContentBackground(.hidden)
            .background(Palette.cream.ignoresSafeArea())
    }
}
