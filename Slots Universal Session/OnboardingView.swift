import SwiftUI

struct OnboardingPage: Identifiable {
    let id: Int
    let title: String
    let highlightedTitle: String
    let subtitle: String
    let assetName: String
}

struct OnboardingView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var page = 0

    private let pages = [
        OnboardingPage(
            id: 0,
            title: "Welcome to",
            highlightedTitle: "Slots Universal Session",
            subtitle: "Build your own game library and track every session with discipline.",
            assetName: "onboarding_welcome_illustration"
        ),
        OnboardingPage(
            id: 1,
            title: "Create Your Personal",
            highlightedTitle: "Game Library",
            subtitle: "Add slots, wheel, crash, plinko and card games.",
            assetName: "onboarding_library_illustration"
        ),
        OnboardingPage(
            id: 2,
            title: "Control Every",
            highlightedTitle: "Session",
            subtitle: "Set bankroll, stop-loss, take-profit and session timers.",
            assetName: "onboarding_session_illustration"
        ),
        OnboardingPage(
            id: 3,
            title: "Understand Your",
            highlightedTitle: "Performance",
            subtitle: "Review ROI, session history and category analytics.",
            assetName: "onboarding_insights_illustration"
        )
    ]

    var body: some View {
        ZStack {
            AppBackground()
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button("Skip") {
                        completeOnboarding()
                    }
                    .font(.body)
                    .foregroundStyle(AppTheme.secondaryText)
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)

                TabView(selection: $page) {
                    ForEach(pages) { item in
                        VStack(spacing: 20) {
                            Spacer(minLength: 36)
                            VStack(spacing: 8) {
                                Text(item.title)
                                    .font(.largeTitle.bold())
                                Text(item.highlightedTitle)
                                    .font(.largeTitle.bold())
                                    .foregroundStyle(AppTheme.primaryGradient)
                            }
                            .multilineTextAlignment(.center)

                            Text(item.subtitle)
                                .font(.title3)
                                .foregroundStyle(AppTheme.secondaryText)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 28)

                            SafeAssetImage(name: item.assetName, mode: .contain)
                                .frame(maxWidth: 390)
                                .frame(height: 330)
                                .padding(.horizontal, 24)

                            if item.id == 0 {
                                Text("18+ only. This is a tracking tool, not a gambling service.")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.secondaryText)
                                    .multilineTextAlignment(.center)
                            }
                            Spacer()
                        }
                        .tag(item.id)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))

                VStack {
                    Button(page == pages.count - 1 ? "Start Using App" : "Continue") {
                        if page == pages.count - 1 {
                            completeOnboarding()
                        } else {
                            withAnimation { page += 1 }
                        }
                    }
                    .buttonStyle(GradientButtonStyle())
                }
                .padding(24)
            }
        }
    }

    private func completeOnboarding() {
        hasCompletedOnboarding = true
    }
}
