import SwiftUI

struct OnboardingView: View {
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false
    @AppStorage("hf_api_token") private var hfToken = ""
    @State private var currentPage = 0
    @State private var tokenInput = ""
    @State private var appeared = false

    var body: some View {
        TabView(selection: $currentPage) {
            welcomePage.tag(0)
            tokenPage.tag(1)
        }
        .tabViewStyle(.page(indexDisplayMode: .always))
        .indexViewStyle(.page(backgroundDisplayMode: .always))
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.easeOut(duration: 0.8).delay(0.15)) { appeared = true }
        }
    }

    // MARK: - Page 1: Welcome

    private var welcomePage: some View {
        ZStack {
            backgroundGradient

            VStack(spacing: 0) {
                Spacer(minLength: 20)

                appIconSection
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : -20)

                Spacer().frame(height: 36)

                VStack(spacing: 28) {
                    ForEach(Array(features.enumerated()), id: \.offset) { i, feature in
                        featureRow(feature, index: i)
                            .opacity(appeared ? 1 : 0)
                            .offset(x: appeared ? 0 : -30)
                            .animation(
                                .spring(response: 0.6, dampingFraction: 0.8).delay(0.3 + Double(i) * 0.1),
                                value: appeared
                            )
                    }
                }
                .padding(.horizontal, 32)

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                        currentPage = 1
                    }
                } label: {
                    Text("Continue")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(.white.opacity(0.2))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(.white.opacity(0.3), lineWidth: 1)
                                )
                        )
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 32)
                .padding(.bottom, 60)
                .opacity(appeared ? 1 : 0)
                .animation(.easeOut(duration: 0.5).delay(0.8), value: appeared)
            }
        }
    }

    private var appIconSection: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(.white.opacity(0.08))
                    .frame(width: 120, height: 120)

                if let icon = appIcon {
                    Image(uiImage: icon)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 80, height: 80)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .shadow(color: .black.opacity(0.3), radius: 12, x: 0, y: 6)
                }
            }

            VStack(spacing: 8) {
                Text("Trending Papers")
                    .font(.system(size: 30, weight: .bold, design: .rounded))

                Text("Discover the most influential AI research")
                    .font(.system(size: 16, weight: .medium))
                    .opacity(0.75)
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
        }
    }

    private func featureRow(_ feature: OnboardingFeature, index: Int) -> some View {
        HStack(spacing: 16) {
            Image(systemName: feature.icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(
                    Circle().fill(.white.opacity(0.15))
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(feature.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                Text(feature.subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.65))
                    .lineLimit(2)
            }

            Spacer(minLength: 0)
        }
    }

    // MARK: - Page 2: Token

    private var tokenPage: some View {
        ZStack {
            backgroundGradient

            VStack(spacing: 0) {
                Spacer(minLength: 40)

                ZStack {
                    Circle()
                        .fill(.white.opacity(0.08))
                        .frame(width: 100, height: 100)
                    Image(systemName: "key.fill")
                        .font(.system(size: 36, weight: .medium))
                        .foregroundStyle(.white)
                        .rotationEffect(.degrees(-45))
                }

                Spacer().frame(height: 24)

                VStack(spacing: 10) {
                    Text("Unlock Full Access")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Text("Add your free Hugging Face API token for annual data, faster loading, and higher rate limits.")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                        .lineSpacing(3)
                }

                Spacer().frame(height: 32)

                VStack(spacing: 16) {
                    HStack(spacing: 10) {
                        Image(systemName: "key.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(.white.opacity(0.5))
                        SecureField("hf_...", text: $tokenInput)
                            .font(.system(size: 15, design: .monospaced))
                            .foregroundStyle(.white)
                            .textContentType(.password)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .tint(.white)
                    }
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(.white.opacity(0.1))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(.white.opacity(0.2), lineWidth: 1)
                            )
                    )

                    if let url = URL(string: "https://huggingface.co/settings/tokens") {
                        Link(destination: url) {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 10, weight: .bold))
                                Text("Get a free token")
                                    .font(.system(size: 13, weight: .medium))
                            }
                            .foregroundStyle(.white.opacity(0.6))
                        }
                    }
                }
                .padding(.horizontal, 32)

                Spacer()

                VStack(spacing: 12) {
                    Button {
                        let trimmed = tokenInput.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !trimmed.isEmpty { hfToken = trimmed }
                        withAnimation { hasSeenOnboarding = true }
                    } label: {
                        Text(tokenInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                             ? "Get Started"
                             : "Save & Get Started")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(AppTheme.accentDeep)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(.white)
                            )
                            .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
                    }
                    .buttonStyle(.plain)

                    Button {
                        withAnimation { hasSeenOnboarding = true }
                    } label: {
                        Text("Skip for now")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.white.opacity(0.6))
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)

                    Text("You can always add this later in Settings.")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.35))
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 60)
            }
        }
    }

    // MARK: - Shared

    private var backgroundGradient: some View {
        LinearGradient(
            colors: [
                AppTheme.accentDeep,
                AppTheme.accent,
                AppTheme.accentLight,
                Color(red: 0.30, green: 0.26, blue: 0.78)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }

    private var appIcon: UIImage? {
        UIImage(named: "AppIcon")
            ?? UIImage(named: "AppIcon60x60")
    }

    private var features: [OnboardingFeature] {
        [
            OnboardingFeature(
                icon: "flame.fill",
                title: "Trending Feed",
                subtitle: "Today's top papers ranked by the community"
            ),
            OnboardingFeature(
                icon: "chart.bar.fill",
                title: "Organization Leaderboard",
                subtitle: "See which labs are driving research forward"
            ),
            OnboardingFeature(
                icon: "person.2.fill",
                title: "Author Profiles",
                subtitle: "Explore any researcher's full publication history"
            ),
            OnboardingFeature(
                icon: "bookmark.fill",
                title: "Save & Share",
                subtitle: "Bookmark papers and share PDFs directly"
            ),
        ]
    }
}

private struct OnboardingFeature {
    let icon: String
    let title: String
    let subtitle: String
}
