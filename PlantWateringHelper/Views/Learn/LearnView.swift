import SwiftUI

struct LearnView: View {
    private let tips = Tip.loadBundled()

    var body: some View {
        NavigationStack {
            List {
                Section("Care tips for beginners") {
                    ForEach(tips) { tip in
                        NavigationLink(value: tip) {
                            HStack(spacing: 12) {
                                Text("\(tip.id)")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(Color.accentColor)
                                    .frame(width: 30, height: 30)
                                    .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(tip.title).font(.subheadline.weight(.semibold))
                                    Text(tip.summary).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Learn")
            .navigationDestination(for: Tip.self) { TipDetailView(tip: $0) }
        }
    }
}

struct TipDetailView: View {
    let tip: Tip

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(tip.summary).font(.title3).foregroundStyle(.secondary)
                Text(tip.body)
                if let link = tip.link {
                    Link(destination: link) {
                        Label("Read more", systemImage: "safari")
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(tip.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
