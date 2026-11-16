import SwiftUI

struct DailyLearningView: View {
    let tips: [Tip]
    @AppStorage private var progressData: Data
    @Environment(\.scenePhase) private var scenePhase

    init(tips: [Tip], accountKey: String) {
        self.tips = tips
        _progressData = AppStorage(wrappedValue: Data(), "learningProgress.v1.\(accountKey)")
    }
    private func progress(at date: Date) -> LearningProgress {
        var value = LearningProgress.decode(progressData)
        value.select(for: date, calendar: .current, tipIDs: tips.map(\.id))
        return value
    }
    private func save(_ value: LearningProgress) {
        if let data = try? JSONEncoder().encode(value) { progressData = data }
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let value = progress(at: context.date)
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Label("Today’s plant lesson", systemImage: "book.pages").foregroundStyle(Palette.oak)
                    Spacer()
                    Text("\(tips.filter { value.readIDs.contains($0.id) }.count)/\(tips.count)")
                        .foregroundStyle(.secondary)
                }
                .font(.caption.weight(.semibold))

                if let tip = tips.first(where: { $0.id == value.selectedID }) {
                    Text(tip.title).font(.title2.bold()).fixedSize(horizontal: false, vertical: true)
                    if let name = tip.illustrationName { SharedCareIllustration(name: name) }
                    else { CareConceptGraphic(tipID: tip.id) }
                    Text(tip.body).font(.body).lineSpacing(4)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Try it on your plant").font(.subheadline.bold())
                        Text(tip.practice).font(.subheadline).foregroundStyle(.secondary)
                    }
                    .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.oakWash, in: RoundedRectangle(cornerRadius: 12))
                    if let link = tip.link { Link("Read the source", destination: link).font(.subheadline) }
                    if value.readIDs.contains(tip.id) {
                        Label("Read for today", systemImage: "checkmark.circle.fill").foregroundStyle(Palette.forest)
                        if tips.contains(where: { !value.readIDs.contains($0.id) }) {
                            Button("Read another lesson") {
                                var next = value
                                next.next(tipIDs: tips.map(\.id))
                                save(next)
                            }
                            .accessibilityIdentifier("learn-next-tip")
                        }
                    } else {
                        Button("Mark as read", systemImage: "checkmark") {
                            var read = value
                            read.markRead(tip.id)
                            save(read)
                        }
                        .buttonStyle(.borderedProminent).tint(Palette.forest)
                        .accessibilityIdentifier("learn-mark-read")
                    }
                } else {
                    Label(tips.isEmpty ? "Lessons are on their way" : "A little wiser, one leaf at a time", systemImage: "leaf")
                        .font(.title2.bold())
                    Text(tips.isEmpty ? "The Field Guide is ready to explore below." : "You’ve read every lesson. Revisit your favorites in the library; new lessons will appear here when they’re added.")
                        .foregroundStyle(.secondary)
                }
                Divider()
                NavigationLink {
                    LearningLibraryView(tips: tips, progressData: $progressData)
                } label: { Label("All plant care lessons", systemImage: "books.vertical") }
            }
            .task(id: value.day) { save(value) }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { save(progress(at: .now)) }
        }
    }
}

struct LearningLibraryView: View {
    let tips: [Tip]
    @Binding var progressData: Data
    private var progress: LearningProgress { .decode(progressData) }
    private func setRead(_ id: Int, read: Bool) {
        var value = progress
        if read { value.markRead(id) } else { value.markUnread(id) }
        if let data = try? JSONEncoder().encode(value) { progressData = data }
    }
    var body: some View {
        List(tips) { tip in
            NavigationLink {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text(tip.title).font(.title.bold())
                        if let name = tip.illustrationName { SharedCareIllustration(name: name) }
                    else { CareConceptGraphic(tipID: tip.id) }
                        Text(tip.body).lineSpacing(4)
                        Text(tip.practice).font(.subheadline).foregroundStyle(.secondary)
                        if let link = tip.link { Link("Read the source", destination: link) }
                        Button(progress.readIDs.contains(tip.id) ? "Mark unread" : "Mark as read") {
                            setRead(tip.id, read: !progress.readIDs.contains(tip.id))
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding().frame(maxWidth: .infinity, alignment: .leading)
                }
                .botanicalBackground()
                .navigationTitle("Plant care").navigationBarTitleDisplayMode(.inline)
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(tip.title).font(.headline)
                        Text(tip.summary).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if progress.readIDs.contains(tip.id) {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.forest)
                            .accessibilityLabel("Read")
                    }
                }
            }
        }
        .botanicalBackground()
        .navigationTitle("Plant care library")
        .safeAreaInset(edge: .bottom) {
            Text("Read history is saved for this account on this device.")
                .font(.caption).foregroundStyle(.secondary).padding(10).frame(maxWidth: .infinity)
                .background(.regularMaterial)
        }
    }
}

/// Small code-drawn teaching figures, with labels instead of baked image text.
struct CareConceptGraphic: View {
    let tipID: Int
    private var concepts: [(String, String)] {
        switch tipID {
        case 4, 10: [("sun.max", "Observe light"), ("curtains.closed", "Filter harsh rays"), ("leaf", "Match the plant")]
        case 6, 7, 8: [("drop", "Moisten the mix"), ("arrow.down", "Let water drain"), ("tray", "Empty the cover")]
        case 9: [("humidity", "Check the air"), ("wind", "Keep air moving"), ("leaf", "Watch new growth")]
        default: [("hand.point.down", "Check the mix"), ("scalemass", "Compare weight"), ("clock", "Water or wait")]
        }
    }
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 12) { steps }
            VStack(alignment: .leading, spacing: 16) { steps }
        }
        .padding(16).frame(maxWidth: .infinity)
        .background(Palette.forest.opacity(0.07), in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }
    private var steps: some View {
        ForEach(Array(concepts.enumerated()), id: \.offset) { _, step in
            VStack(spacing: 10) {
                Image(systemName: step.0).font(.system(size: 25, weight: .light)).foregroundStyle(Palette.forest).accessibilityHidden(true)
                Text(step.1).font(.caption.weight(.medium)).multilineTextAlignment(.center)
            }
            .frame(minWidth: 75, maxWidth: .infinity)
        }
    }
}
