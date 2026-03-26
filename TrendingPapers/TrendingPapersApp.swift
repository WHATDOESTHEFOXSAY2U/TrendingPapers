import SwiftUI

@main
struct TrendingPapersApp: App {
    @StateObject private var viewModel = PapersViewModel()
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false

    var body: some Scene {
        WindowGroup {
            if hasSeenOnboarding {
                MainTabView(viewModel: viewModel)
                    .environmentObject(viewModel)
            } else {
                OnboardingView()
            }
        }
    }
}

struct MainTabView: View {
    @ObservedObject var viewModel: PapersViewModel
    @AppStorage("appearance") private var appearance = 0
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView {
            FeedView()
                .environmentObject(viewModel)
                .tabItem { Label("Trending", systemImage: "flame.fill") }

            LeaderboardView()
                .environmentObject(viewModel)
                .tabItem { Label("Leaderboard", systemImage: "chart.bar.fill") }

            BookmarksView(viewModel: viewModel)
                .tabItem { Label("Saved", systemImage: "bookmark.fill") }

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
        .tint(AppTheme.accent)
        .preferredColorScheme(appearance == 1 ? .light : appearance == 2 ? .dark : nil)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                Task { await viewModel.refreshIfStale() }
            }
        }
    }
}

struct SettingsView: View {
    @AppStorage("appearance") private var appearance = 0
    @AppStorage("hf_api_token") private var hfToken = ""
    @State private var tokenInput = ""
    @State private var showTokenSaved = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 12) {
                        if let icon = UIImage(named: "AppIcon") ?? UIImage(named: "AppIcon60x60") {
                            Image(uiImage: icon)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 52, height: 52)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .shadow(color: AppTheme.accent.opacity(0.2), radius: 6, x: 0, y: 2)
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Trending Papers")
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                            Text("AI research from Hugging Face")
                                .font(.system(size: 12))
                                .foregroundStyle(AppTheme.secondaryText)
                            Text("v\(Bundle.main.releaseVersion)")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(AppTheme.tertiaryText)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Appearance") {
                    Picker("Theme", selection: $appearance) {
                        Text("System").tag(0)
                        Text("Light").tag(1)
                        Text("Dark").tag(2)
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    HStack {
                        Image(systemName: "key.fill")
                            .foregroundStyle(AppTheme.accent)
                            .font(.system(size: 14))
                        SecureField("hf_...", text: $tokenInput)
                            .font(.system(size: 14, design: .monospaced))
                            .textContentType(.password)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                        if !tokenInput.isEmpty {
                            Button {
                                hfToken = tokenInput.trimmingCharacters(in: .whitespacesAndNewlines)
                                showTokenSaved = true
                                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { showTokenSaved = false }
                            } label: {
                                Text(showTokenSaved ? "Saved" : "Save")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(showTokenSaved ? .green : AppTheme.accent)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } header: {
                    Text("Hugging Face API Token")
                } footer: {
                    Text("Speeds up loading when browsing lots of data. Free at huggingface.co/settings/tokens")
                }

                Section("Sources") {
                    sourceLink("Hugging Face Papers", icon: "globe", urlString: "https://huggingface.co/papers/trending")
                    sourceLink("arXiv", icon: "doc.text", urlString: "https://arxiv.org")
                    sourceLink("GitHub", icon: "chevron.left.forwardslash.chevron.right", urlString: "https://github.com")
                }

                Section("Data & Privacy") {
                    row("Bookmarks", "Stored on this device")
                    row("Accounts", "Not required")
                    Text("Paper metadata is loaded from external providers and may change or disappear over time.")
                        .font(.system(size: 13))
                        .foregroundStyle(AppTheme.secondaryText)
                }

                Section("About") {
                    row("Build", Bundle.main.buildNumber)
                    row("Platform", "iOS 17+")
                    row("Framework", "SwiftUI")
                }
            }
            .navigationTitle("Settings")
            .onAppear { tokenInput = hfToken }
        }
    }

    private func sourceLink(_ title: String, icon: String, urlString: String) -> some View {
        Group {
            if let url = URL(string: urlString) {
                Link(destination: url) {
                    HStack {
                        Label(title, systemImage: icon)
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 10))
                            .foregroundStyle(AppTheme.tertiaryText)
                    }
                }
            }
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value).foregroundStyle(AppTheme.secondaryText)
        }
    }
}

private extension Bundle {
    var releaseVersion: String {
        infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    var buildNumber: String {
        infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}
