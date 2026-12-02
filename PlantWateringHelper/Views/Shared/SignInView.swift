import SwiftUI

/// Google sign-in through Supabase Auth. Without Supabase configured, the button opens sample data.
struct SignInView: View {
    @Environment(PlantStore.self) private var store
    @State private var isSigningIn = false

    private var footnote: String {
        if store.isMisconfigured {
            // Builds without Secrets.xcconfig (e.g. the shared demo build): calm wording, not an error.
            return "Demo version: opens sample plants. No account needed."
        }
        return store.isConnected ? "Your plants are saved to your account." : "Demo mode with sample data."
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.91, green: 0.96, blue: 0.93),
                                    Color(red: 0.72, green: 0.85, blue: 0.76)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                Spacer()
                Image("AppLogo")   // same artwork as the app icon, on a transparent background
                    .resizable()
                    .scaledToFit()
                    .frame(width: 170, height: 170)
                    .shadow(color: .black.opacity(0.12), radius: 10, y: 6)
                    .accessibilityHidden(true)
                Text("Plant Watering\nHelper")
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                Text("Build a plant care routine — check the soil before watering.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                Spacer()
                if let error = store.signInError {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                }
                Button {
                    isSigningIn = true
                    Task {
                        await store.signIn()
                        isSigningIn = false
                    }
                } label: {
                    HStack(spacing: 10) {
                        if isSigningIn {
                            ProgressView()
                        } else {
                            Image(systemName: "g.circle.fill").font(.title3)
                        }
                        Text("Sign in with Google").font(.headline)
                    }
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(.white, in: Capsule())
                    .shadow(color: .black.opacity(0.12), radius: 6, y: 2)
                }
                .disabled(isSigningIn)
                .padding(.horizontal, 28)
                Text(footnote)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
                    .padding(.bottom, 12)
            }
        }
    }
}

#Preview {
    SignInView().environment(PlantStore.mock())
}
