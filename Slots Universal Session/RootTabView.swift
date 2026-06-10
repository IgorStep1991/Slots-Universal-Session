import SwiftUI

struct RootTabView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        @Bindable var store = store
        TabView(selection: $store.selectedTab) {
            NavigationStack {
                LibraryView()
            }
            .tabItem { Label("Library", systemImage: "gamecontroller") }
            .tag(AppTab.library)

            NavigationStack {
                HistoryView()
            }
            .tabItem { Label("History", systemImage: "clock") }
            .tag(AppTab.history)

            NavigationStack {
                GameEditorView()
                    .id(store.createRequestID)
            }
            .tabItem { Label("Create", systemImage: "plus.circle.fill") }
            .tag(AppTab.create)

            NavigationStack {
                InsightsView()
            }
            .tabItem { Label("Insights", systemImage: "chart.xyaxis.line") }
            .tag(AppTab.insights)

            NavigationStack {
                ProfileView()
            }
            .tabItem { Label("Profile", systemImage: "person") }
            .tag(AppTab.profile)
        }
        .tint(AppTheme.cyan)
        .overlay(alignment: .top) {
            if store.activeSession != nil {
                ActiveSessionBanner()
            }
        }
    }
}

struct ActiveSessionBanner: View {
    @Environment(AppStore.self) private var store
    @State private var showSession = false

    var body: some View {
        Button {
            showSession = true
        } label: {
            HStack {
                Image(systemName: "timer")
                Text("Session in progress")
                    .font(.subheadline.bold())
                Spacer()
                Text(store.activeSession?.gameName ?? "")
                    .font(.caption)
                    .lineLimit(1)
                Image(systemName: "chevron.right")
            }
            .padding(.horizontal, 14)
            .frame(height: 42)
            .foregroundStyle(.white)
            .background(AppTheme.primaryGradient)
            .clipShape(Capsule())
            .padding(.horizontal)
        }
        .padding(.top, 4)
        .fullScreenCover(isPresented: $showSession) {
            LiveSessionView()
        }
    }
}
