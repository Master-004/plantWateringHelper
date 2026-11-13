import SwiftUI

enum Palette {
    static let tints: [Color] = [
        Color(red: 0.81, green: 0.91, blue: 0.84),
        Color(red: 0.90, green: 0.88, blue: 0.78),
        Color(red: 0.83, green: 0.89, blue: 0.93),
        Color(red: 0.92, green: 0.84, blue: 0.81),
    ]

    static func tint(_ index: Int) -> Color { tints[abs(index) % tints.count] }
}

/// A plant's picture: its Plant Icon on a soft tinted circle (photos arrive with Supabase Storage).
struct PlantThumb: View {
    let plant: Plant
    var size: CGFloat = 38

    var body: some View {
        PlantIconView(icon: plant.icon, tint: plant.tint, size: size)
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
        case .late: .orange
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
