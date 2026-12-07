import SwiftUI

/// "Can't find your plant?" — a short form that asks for a plant type to be added in a future
/// update. It never adds a plant or a care routine. A failed send keeps the draft.
struct PlantRequestForm: View {
    @Environment(PlantStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var commonName: String
    @State private var scientificName = ""
    @State private var notes = ""
    @State private var sending = false
    @State private var errorMessage: String?
    @State private var sent = false
    /// One id per draft, so retrying after a timeout can't send it twice.
    @State private var requestID = UUID()

    init(prefill: String = "") {
        _commonName = State(initialValue: FormValidation.trimmed(prefill))
    }

    private var validation: String? {
        FormValidation.plantRequest(commonName: commonName, scientificName: scientificName, notes: notes)
    }

    var body: some View {
        NavigationStack {
            Group {
                if sent { confirmation } else { form }
            }
            .botanicalBackground()
            .navigationTitle(sent ? "Request sent" : "Request a plant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if sent {
                    ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
                } else {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Send") { send() }
                            .disabled(validation != nil || sending)
                            .accessibilityIdentifier("send-plant-request")
                    }
                }
            }
        }
        .tint(Palette.forest)
        .interactiveDismissDisabled(sending)
    }

    private var form: some View {
        Form {
            Section {
                TextField("Plant name, e.g. Bird of paradise", text: $commonName)
                    .accessibilityIdentifier("request-common-name")
                TextField("Botanical name (optional)", text: $scientificName)
                    .autocorrectionDisabled()
                TextField("Anything else? (optional)", text: $notes, axis: .vertical)
                    .lineLimit(3...6)
            } footer: {
                Text("Accepted plants are added in a future app update, with their own artwork and guide. Your request doesn't include your plants or photos.")
            }
            if let message = errorMessage ?? (commonName.isEmpty ? nil : validation) {
                Section {
                    Label(message, systemImage: "exclamationmark.circle")
                        .font(.footnote).foregroundStyle(Palette.late)
                }
            }
            if sending {
                Section { ProgressView("Sending…").frame(maxWidth: .infinity) }
            }
        }
    }

    private var confirmation: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 52)).foregroundStyle(Palette.forest)
            Text("Request received").font(.title2.bold())
            Text("Thanks! You can check on \(FormValidation.trimmed(commonName)) in Settings → Plant requests.")
                .multilineTextAlignment(.center).foregroundStyle(.secondary)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("plant-request-sent")
    }

    private func send() {
        sending = true
        errorMessage = nil
        Task {
            do {
                try await store.submitPlantRequest(PlantRequest(
                    id: requestID, commonName: commonName,
                    scientificName: scientificName, notes: notes))
                withAnimation { sent = true }
            } catch {
                errorMessage = error.localizedDescription
            }
            sending = false
        }
    }
}

/// Settings → Plant requests: what you've asked for and where each request stands.
struct MyPlantRequestsView: View {
    @Environment(PlantStore.self) private var store
    @State private var loadError: String?
    @State private var showingForm = false

    var body: some View {
        List {
            if let loadError {
                Section { Label(loadError, systemImage: "wifi.exclamationmark").foregroundStyle(Palette.late) }
            }
            if store.plantRequests.isEmpty && loadError == nil {
                Section {
                    ContentUnavailableView {
                        Label("No requests yet", systemImage: "leaf")
                    } description: {
                        Text("Can't find your plant type? Ask for it, and accepted plants arrive in a future update.")
                    }
                }
            }
            if !store.plantRequests.isEmpty {
                Section {
                    ForEach(store.plantRequests) { row($0) }
                } header: { Text("Your requests").foregroundStyle(Palette.oak) }
            }
            Section {
                Button { showingForm = true } label: {
                    Label("Request a plant type", systemImage: "plus.circle")
                }
                .accessibilityIdentifier("new-plant-request")
            }
        }
        .botanicalBackground()
        .navigationTitle("Plant requests")
        .task { await refresh() }
        .refreshable { await refresh() }
        .sheet(isPresented: $showingForm) { PlantRequestForm() }
    }

    private func refresh() async {
        do { try await store.loadPlantRequests(); loadError = nil }
        catch { loadError = error.localizedDescription }
    }

    private func row(_ request: PlantRequest) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(request.commonName).font(.body.weight(.semibold))
                    if let scientific = request.scientificName {
                        Text(scientific).font(.caption).italic().foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 8)
                Label(request.status.label, systemImage: request.status.symbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(request.status == .available ? Palette.forest : Palette.oak)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background((request.status == .available ? Palette.forest : Palette.oak).opacity(0.12), in: Capsule())
            }
            if let update = request.publicUpdate {
                Text(update).font(.subheadline).foregroundStyle(.secondary)
            }
            if request.status == .available {
                if let id = request.resolvedSpeciesID, FieldGuide.shared.species(id: id) != nil {
                    NavigationLink(value: GuideRoute(speciesID: id)) {
                        Text("Open its guide").font(.subheadline.weight(.semibold))
                    }
                } else if let version = request.availableInVersion {
                    Text("Available in version \(version). Update the app to add it.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Text("Sent \(request.createdAt.formatted(date: .abbreviated, time: .omitted))")
                .font(.caption2).foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

/// The "Can't find your plant?" link used in the type picker and the Field Guide search.
struct RequestPlantLink: View {
    var search = ""
    @State private var showingForm = false

    var body: some View {
        Button { showingForm = true } label: {
            Label("Can't find your plant? Request it", systemImage: "plus.bubble")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.forest)
        }
        .accessibilityIdentifier("request-plant-link")
        .sheet(isPresented: $showingForm) { PlantRequestForm(prefill: search) }
    }
}
