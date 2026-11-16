import SwiftUI

/// Learn's daily lesson card: a short preview that opens the full lesson. A lesson counts as
/// read when you reach its end; bookmarks keep lessons to come back to (GLOSSARY: Care Tip).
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
        // Separate List rows (one link per row): the lesson preview, Next, and the library.
        let value = progress(at: .now)
        Group {
            if let tip = tips.first(where: { $0.id == value.selectedID }) {
                let isRead = value.readIDs.contains(tip.id)
                NavigationLink {
                    TipLessonView(tip: tip, tips: tips, progressData: $progressData)
                } label: {
                    VStack(alignment: .leading, spacing: 12) {
                        header(value)
                        HStack(alignment: .top, spacing: 14) {
                            LessonThumb(tip: tip, size: 76)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(tip.title).font(.headline).foregroundStyle(.primary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text(tip.summary).font(.subheadline).foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Label(isRead ? "Read · open again" : "Read lesson",
                                      systemImage: isRead ? "checkmark.circle.fill" : "book")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Palette.forest)
                                    .padding(.top, 4)
                                    .accessibilityIdentifier(isRead ? "learn-today-read" : "learn-read-label")
                            }
                        }
                    }
                }
                .accessibilityIdentifier("learn-read-today")

                if isRead, tips.contains(where: { !value.readIDs.contains($0.id) }) {
                    Button {
                        var next = value
                        next.next(tipIDs: tips.map(\.id))
                        save(next)
                    } label: {
                        Label("Show the next lesson", systemImage: "arrow.right.circle")
                            .foregroundStyle(Palette.forest)
                    }
                    .accessibilityIdentifier("learn-next-tip")
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    header(value)
                    Label(tips.isEmpty ? "Lessons are on their way" : "A little wiser, one leaf at a time", systemImage: "leaf")
                        .font(.headline)
                    Text(tips.isEmpty ? "The Field Guide is ready to explore below." : "You’ve read every lesson. Revisit your favorites in the library.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
            }

            NavigationLink {
                LearningLibraryView(tips: tips, progressData: $progressData)
            } label: {
                HStack {
                    Label("All plant care lessons", systemImage: "books.vertical")
                    Spacer()
                    if !value.savedIDs.isEmpty {
                        Label("\(value.savedIDs.count) saved", systemImage: "bookmark.fill")
                            .font(.caption).foregroundStyle(Palette.oak)
                    }
                }
            }
            .accessibilityIdentifier("learn-library")
        }
        .task(id: value.day) { save(value) }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { save(progress(at: .now)) }
        }
    }

    private func header(_ value: LearningProgress) -> some View {
        HStack {
            Label("Today’s plant lesson", systemImage: "book.pages").foregroundStyle(Palette.oak)
            Spacer()
            Text("\(tips.filter { value.readIDs.contains($0.id) }.count) of \(tips.count) read")
                .foregroundStyle(.secondary)
        }
        .font(.caption.weight(.semibold))
    }
}

/// A lesson's picture: its care illustration when there is one, otherwise its topic icon.
struct LessonThumb: View {
    let tip: Tip
    var size: CGFloat = 52

    var body: some View {
        Group {
            if let name = tip.illustrationName {
                Image(name).resizable().scaledToFill()
            } else {
                Image(systemName: tip.symbol)
                    .font(.system(size: size * 0.4))
                    .foregroundStyle(Palette.oak)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Palette.oakWash)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.2))
        .accessibilityHidden(true)
    }
}

/// The full lesson. Reaching the end marks it read; the bookmark saves it for later.
struct TipLessonView: View {
    let tip: Tip
    let tips: [Tip]
    @Binding var progressData: Data
    private var progress: LearningProgress { .decode(progressData) }
    private func update(_ change: (inout LearningProgress) -> Void) {
        var value = progress
        change(&value)
        if let data = try? JSONEncoder().encode(value) { progressData = data }
    }

    var body: some View {
        let isRead = progress.readIDs.contains(tip.id)
        let isSaved = progress.savedIDs.contains(tip.id)
        ScrollView {
            // Lazy so the end marker only appears once you have actually scrolled to it.
            LazyVStack(alignment: .leading, spacing: 18) {
                Text(tip.title).font(.title2.bold())
                if let name = tip.illustrationName { SharedCareIllustration(name: name) }
                else { CareConceptGraphic(tipID: tip.id) }
                Text(tip.body).lineSpacing(4)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Try it on your plant").font(.subheadline.bold())
                    Text(tip.practice).font(.subheadline).foregroundStyle(.secondary)
                }
                .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.oakWash, in: RoundedRectangle(cornerRadius: 12))
                if let link = tip.link { Link("Read the source", destination: link).font(.subheadline) }

                VStack(alignment: .leading, spacing: 12) {
                    Divider()
                    Label(isRead ? "Lesson read" : "Scroll to the end to finish", systemImage: isRead ? "checkmark.circle.fill" : "arrow.down")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isRead ? Palette.forest : .secondary)
                        .accessibilityIdentifier("lesson-read-state")
                    if let nextID = progress.nextUnread(after: tip.id, tipIDs: tips.map(\.id)),
                       let next = tips.first(where: { $0.id == nextID }) {
                        NavigationLink {
                            TipLessonView(tip: next, tips: tips, progressData: $progressData)
                        } label: {
                            HStack(spacing: 12) {
                                LessonThumb(tip: next, size: 44)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Next lesson").font(.caption).foregroundStyle(.secondary)
                                    Text(next.title).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
                            }
                            .padding(12)
                            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("lesson-next")
                    }
                }
                .onAppear { if !isRead { update { $0.markRead(tip.id) } } }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .botanicalBackground()
        .navigationTitle("Plant care")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button { update { $0.toggleSaved(tip.id) } } label: {
                Label(isSaved ? "Saved" : "Save for later", systemImage: isSaved ? "bookmark.fill" : "bookmark")
            }
            .tint(Palette.oak)
            .accessibilityIdentifier("lesson-save")
        }
    }
}

struct LearningLibraryView: View {
    let tips: [Tip]
    @Binding var progressData: Data
    private var progress: LearningProgress { .decode(progressData) }

    var body: some View {
        let saved = tips.filter { progress.savedIDs.contains($0.id) }
        List {
            if !saved.isEmpty {
                Section {
                    ForEach(saved) { row($0) }
                } header: { Text("Saved for later").foregroundStyle(Palette.oak) }
            }
            Section {
                ForEach(tips) { row($0) }
            } header: { Text("All lessons").foregroundStyle(Palette.oak) }
            footer: { Text("Read history and bookmarks are saved for this account on this device.") }
        }
        .botanicalBackground()
        .navigationTitle("Plant care lessons")
    }

    private func row(_ tip: Tip) -> some View {
        NavigationLink {
            TipLessonView(tip: tip, tips: tips, progressData: $progressData)
        } label: {
            HStack(spacing: 12) {
                LessonThumb(tip: tip, size: 48)
                VStack(alignment: .leading, spacing: 3) {
                    Text(tip.title).font(.subheadline.weight(.semibold))
                    Text(tip.summary).font(.caption).foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                if progress.savedIDs.contains(tip.id) {
                    Image(systemName: "bookmark.fill").foregroundStyle(Palette.oak).accessibilityLabel("Saved")
                }
                if progress.readIDs.contains(tip.id) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.forest).accessibilityLabel("Read")
                }
            }
            .padding(.vertical, 2)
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
