import SwiftUI
import WidgetKit

@main
struct PlantHelperWidgets: WidgetBundle {
    var body: some Widget {
        SoilCheckWidget()
    }
}

/// "Which plants need a soil check today?" on the Home Screen and Lock Screen.
struct SoilCheckWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SoilCheckWidget", provider: SoilCheckProvider()) { entry in
            SoilCheckWidgetView(entry: entry)
                .containerBackground(Color("WidgetBackground"), for: .widget)
        }
        .configurationDisplayName("Soil checks")
        .description("The plants due for a soil check today.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct SoilCheckEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
}

/// Reads what the app last shared and plans entries for each coming midnight, so "due today"
/// stays right even if the app isn't opened. The app also asks for a refresh on every change.
struct SoilCheckProvider: TimelineProvider {
    func placeholder(in context: Context) -> SoilCheckEntry {
        SoilCheckEntry(date: .now, snapshot: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (SoilCheckEntry) -> Void) {
        completion(SoilCheckEntry(date: .now, snapshot: context.isPreview ? .sample : (WidgetSnapshot.load() ?? .sample)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SoilCheckEntry>) -> Void) {
        let snapshot = WidgetSnapshot.load()
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let midnights = (1...3).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
        let entries = [SoilCheckEntry(date: .now, snapshot: snapshot)]
            + midnights.map { SoilCheckEntry(date: $0, snapshot: snapshot) }
        completion(Timeline(entries: entries, policy: .after(midnights.last ?? .now)))
    }
}

// MARK: - Views

struct SoilCheckWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: SoilCheckEntry

    private var due: [WidgetSnapshot.Plant] { entry.snapshot?.due(on: entry.date) ?? [] }

    var body: some View {
        if let snapshot = entry.snapshot, snapshot.signedIn {
            switch family {
            case .accessoryCircular: circular
            case .accessoryRectangular: rectangular(snapshot)
            case .accessoryInline: inline
            case .systemMedium: medium(snapshot)
            default: small(snapshot)
            }
        } else {
            openTheApp
        }
    }

    // Home Screen, small: the count and up to three plant icons.
    private func small(_ snapshot: WidgetSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Check soil", systemImage: "drop")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color("Oak"))
            if due.isEmpty {
                Spacer(minLength: 0)
                Image("can_resting").resizable().scaledToFit().frame(maxHeight: 52)
                    .frame(maxWidth: .infinity)
                Text("All caught up").font(.subheadline.weight(.semibold))
                if let next = snapshot.next(after: entry.date) {
                    Text("Next: \(next.name) \(dayText(snapshot.daysUntilDue(next, from: entry.date)))")
                        .font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                }
            } else {
                Text("\(due.count)")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .foregroundStyle(Color("Forest"))
                    .contentTransition(.numericText())
                Text(due.count == 1 ? "plant today" : "plants today")
                    .font(.caption).foregroundStyle(.secondary)
                Spacer(minLength: 0)
                HStack(spacing: -8) {
                    ForEach(due.prefix(3), id: \.id) { PlantBadge(plant: $0, size: 30) }
                    if due.count > 3 {
                        Text("+\(due.count - 3)").font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary).padding(.leading, 12)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // Home Screen, medium: today's list with each plant's status.
    private func medium(_ snapshot: WidgetSnapshot) -> some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Label("Check soil", systemImage: "drop")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color("Oak"))
                Text("\(due.count)")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(Color("Forest"))
                Text(due.count == 1 ? "plant today" : "plants today")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .frame(width: 84, alignment: .leading)

            VStack(alignment: .leading, spacing: 7) {
                if due.isEmpty {
                    HStack(spacing: 10) {
                        Image("can_resting").resizable().scaledToFit().frame(width: 46)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("All caught up").font(.subheadline.weight(.semibold))
                            if let next = snapshot.next(after: entry.date) {
                                Text("Next: \(next.name) \(dayText(snapshot.daysUntilDue(next, from: entry.date)))")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .frame(maxHeight: .infinity)
                } else {
                    ForEach(due.prefix(3), id: \.id) { plant in
                        HStack(spacing: 8) {
                            PlantBadge(plant: plant, size: 28)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(plant.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                                Text(statusText(snapshot.daysUntilDue(plant, from: entry.date)) + (plant.room.map { " · \($0)" } ?? ""))
                                    .font(.caption2)
                                    .foregroundStyle(snapshot.daysUntilDue(plant, from: entry.date) < 0 ? Color.orange : Color("Forest"))
                                    .lineLimit(1)
                            }
                        }
                    }
                    if due.count > 3 {
                        Text("and \(due.count - 3) more").font(.caption2).foregroundStyle(.secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // Lock Screen
    private var circular: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Image(systemName: "drop.fill").font(.caption2)
                Text("\(due.count)").font(.title3.weight(.bold))
            }
        }
        .widgetAccentable()
    }

    private func rectangular(_ snapshot: WidgetSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Label(due.isEmpty ? "All caught up" : "\(due.count) to check today", systemImage: "drop.fill")
                .font(.headline)
                .widgetAccentable()
            Text(due.isEmpty ? (snapshot.next(after: entry.date).map { "Next: \($0.name)" } ?? "No soil checks due")
                             : due.prefix(3).map(\.name).joined(separator: ", "))
                .font(.caption).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var inline: some View {
        Label(due.isEmpty ? "Plants all caught up" : "\(due.count) plant\(due.count == 1 ? "" : "s") to check", systemImage: "drop.fill")
    }

    private var openTheApp: some View {
        VStack(spacing: 6) {
            Image(systemName: "leaf").font(.title2).foregroundStyle(Color("Forest"))
            if family != .accessoryInline && family != .accessoryCircular {
                Text("Open Plant Helper to see your plants").font(.caption).multilineTextAlignment(.center)
            }
        }
    }

    private func statusText(_ days: Int) -> String {
        switch days {
        case ..<(-1): "\(-days) days late"
        case -1: "1 day late"
        default: "Due today"
        }
    }

    private func dayText(_ days: Int) -> String {
        days == 1 ? "tomorrow" : "in \(days) days"
    }
}

/// A plant's icon on a soft circle (a leaf when it has no icon).
private struct PlantBadge: View {
    let plant: WidgetSnapshot.Plant
    let size: CGFloat

    var body: some View {
        Group {
            if let icon = plant.icon, UIImage(named: icon) != nil {
                Image(icon).resizable().scaledToFit().padding(size * 0.08)
            } else {
                Image(systemName: "leaf.fill").font(.system(size: size * 0.45)).foregroundStyle(Color("Forest"))
            }
        }
        .frame(width: size, height: size)
        .background(Color("Forest").opacity(0.15), in: Circle())
        .overlay(Circle().strokeBorder(Color("WidgetBackground"), lineWidth: 1.5))
    }
}

extension WidgetSnapshot {
    /// Shown in the widget gallery before the app has shared anything.
    static var sample: WidgetSnapshot {
        let today = Calendar.current.startOfDay(for: .now)
        func day(_ offset: Int) -> Date { Calendar.current.date(byAdding: .day, value: offset, to: today) ?? today }
        return WidgetSnapshot(plants: [
            .init(id: UUID(), name: "Pothos", icon: "pothos", room: "Kitchen", dueDate: day(-1)),
            .init(id: UUID(), name: "Monstera", icon: "monstera", room: "Living Room", dueDate: day(0)),
            .init(id: UUID(), name: "Snake plant", icon: "snake_plant", room: "Bedroom", dueDate: day(0)),
            .init(id: UUID(), name: "Fern", icon: "parlor_palm", room: "Living Room", dueDate: day(2)),
        ], signedIn: true)
    }
}

#Preview(as: .systemSmall) {
    SoilCheckWidget()
} timeline: {
    SoilCheckEntry(date: .now, snapshot: .sample)
}

#Preview(as: .systemMedium) {
    SoilCheckWidget()
} timeline: {
    SoilCheckEntry(date: .now, snapshot: .sample)
}
