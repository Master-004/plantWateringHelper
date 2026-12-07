import GoogleSignIn
import SwiftUI

@main
struct PlantWateringHelperApp: App {
    // Launch arguments make demo screenshots repeatable:
    //   -skipSignIn          offline demo: sample data, already signed in, no Supabase
    //   -demoSignedOut       offline demo starting on the sign-in screen
    //   -startTab calendar   open on a given tab (house | calendar | learn | settings)
    //   -emptyAccount        with -skipSignIn: a brand-new account with nothing in it
    @State private var store = Self.makeStore()
    @State private var watering = WateringAnimator()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .tint(Palette.forest)
                .environment(store)
                .environment(watering)
                .task { store.start() }
                // Google's sign-in sheet returns to the app through its URL scheme.
                .onOpenURL { url in _ = GIDSignIn.sharedInstance.handle(url) }
                // SPEC §6.3 (a): recompute reminders whenever the app comes back to the foreground.
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { store.scheduleReminders() }
                }
        }
    }

    init() {
        AppTips.configure()   // just-in-time tips (before any view asks for one)
    }

    @MainActor
    private static func makeStore() -> PlantStore {
        if DemoLaunch.has("-resetShelfPreferences") {
            UserDefaults.standard.removeObject(forKey: "roomShelfOrders.v1")
            UserDefaults.standard.removeObject(forKey: "roomDisplayMode.v1")
        }
        if DemoLaunch.has("-resetLearningPreferences") {
            UserDefaults.standard.removeObject(forKey: "learningProgress.v1.demo")
        }
        if DemoLaunch.has("-skipSignIn") { return .mock(signedIn: true) }
        if DemoLaunch.has("-demoSignedOut") { return .mock(signedIn: false) }   // sign-in screen, offline
        if let client = SupabaseConfig.makeClient() {
            return PlantStore(backend: SupabaseBackend(client: client))
        }
        // No Secrets.xcconfig yet: sample data, with a warning on the sign-in screen.
        let store = PlantStore.mock(signedIn: false, misconfigured: true)
        return store
    }
}

struct RootView: View {
    @Environment(PlantStore.self) private var store

    var body: some View {
        @Bindable var store = store
        Group {
            switch store.phase {
            case .checkingSession:
                ProgressView()
                    .controlSize(.large)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .signedOut:
                SignInView()
            case .loading:
                ProgressView("Loading your plants…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .loadFailed(let message):
                ContentUnavailableView {
                    Label("Couldn't load your plants", systemImage: "wifi.exclamationmark")
                } description: {
                    Text(message)
                } actions: {
                    Button("Retry") { Task { await store.reload() } }
                        .buttonStyle(.borderedProminent)
                        .foregroundStyle(Palette.onForest)
                    Button("Sign out") { Task { await store.signOut() } }
                }
            case .ready:
                MainTabView()
                    .overlay { WateringOverlay() }
                    .overlay { TipSpotlightOverlay() }
                    .overlay { UndoBar() }   // above the tip dim: confirming an action matters more
            }
        }
        #if DEBUG
        // Recording aid: visible touch circles (docs/demo/record_walkthrough.sh).
        .background { if DemoLaunch.has("-showTouches") { TouchIndicatorInstaller().allowsHitTesting(false) } }
        #endif
        .alert("Not saved", isPresented: Binding(get: { store.saveError != nil },
                                                set: { if !$0 { store.saveError = nil } })) {
            Button("Refresh saved data") { Task { await store.refreshSavedData() } }
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.saveError ?? "")
        }
    }
}

enum AppTab: String, Hashable {
    case house, calendar, learn, settings
}

struct MainTabView: View {
    @State private var selection: AppTab = {
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-startTab"), i + 1 < args.count,
           let tab = AppTab(rawValue: args[i + 1]) {
            return tab
        }
        return .house
    }()

    private let reminders = ReminderScheduler.shared

    var body: some View {
        TabView(selection: $selection) {
            HouseView()
                .tabItem { Label("House", systemImage: "house") }
                .tag(AppTab.house)
            CareCalendarView()
                .tabItem { Label("Calendar", systemImage: "calendar") }
                .tag(AppTab.calendar)
            LearnView()
                .tabItem { Label("Learn", systemImage: "book") }
                .tag(AppTab.learn)
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(AppTab.settings)
        }
        // Tapping a reminder notification opens House.
        .onChange(of: reminders.openHouseRequests) { selection = .house }
    }
}
