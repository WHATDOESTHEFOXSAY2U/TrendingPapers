import SwiftUI

struct LeaderboardView: View {
    @StateObject private var viewModel = LeaderboardViewModel()
    @EnvironmentObject var papersViewModel: PapersViewModel
    @State private var selectedOrg: OrganizationSummary?
    @State private var orgSearchText = ""
    @State private var showScoringDetail = false
    @FocusState private var isSearchFocused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    controlsSection
                        .padding(.horizontal)

                    if let error = viewModel.errorMessage {
                        ErrorBanner(message: error) {
                            Task { await viewModel.refresh() }
                        }
                        .padding(.horizontal)
                    }

                    contentSection
                }
                .padding(.top, 4)
            }
            .background(AppTheme.pageBg)
            .refreshable { await viewModel.refresh() }
            .navigationTitle("Leaderboard")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    leaderboardSortMenu
                }
            }
            .navigationDestination(item: $selectedOrg) { org in
                OrganizationProfileView(
                    summary: org,
                    isBookmarked: { papersViewModel.isBookmarked($0) },
                    onBookmark: { papersViewModel.toggleBookmark(for: $0) },
                    initialFilter: viewModel.selectedFilter,
                    initialYear: viewModel.selectedYear,
                    initialMonth: viewModel.selectedMonth
                )
            }
            .task { await viewModel.loadIfNeeded() }
        }
    }

    // MARK: - Controls

    private var controlsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "trophy.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(AppTheme.rank1)
                Text("Top Organizations \(filterPeriodDescription)")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppTheme.primaryText)
            }
            .padding(.bottom, 2)

            FilterBarView(selectedFilter: $viewModel.selectedFilter) {
                viewModel.changeFilter($0)
            }

            if viewModel.selectedFilter == .monthly {
                MonthPickerBar(
                    year: $viewModel.selectedYear,
                    month: $viewModel.selectedMonth,
                    onChange: viewModel.changeMonth
                )
            }

            if viewModel.selectedFilter == .annually {
                YearPickerBar(selectedYear: viewModel.selectedYear) {
                    viewModel.changeYear($0)
                }
            }

            if !viewModel.organizations.isEmpty && !viewModel.isLoading {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 13))
                        .foregroundStyle(AppTheme.tertiaryText)
                    TextField("Search organizations...", text: $orgSearchText)
                        .font(.system(size: 14))
                        .focused($isSearchFocused)
                    if !orgSearchText.isEmpty {
                        Button { orgSearchText = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(AppTheme.tertiaryText)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(Color(.quaternarySystemFill))
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.inputRadius, style: .continuous))

                HStack(spacing: 4) {
                    Text("\(displayedOrganizations.count)")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(AppTheme.primaryText)
                    Text("organizations")
                        .font(.system(size: 13))
                        .foregroundStyle(AppTheme.secondaryText)
                    Spacer()
                }

                scoringExplainer
            }
        }
    }

    private var scoringExplainer: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) { showScoringDetail.toggle() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chart.bar.doc.horizontal")
                        .font(.system(size: 10, weight: .semibold))
                    Text("Impact Score")
                        .font(.system(size: 11, weight: .medium))
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 8, weight: .bold))
                        .rotationEffect(.degrees(showScoringDetail ? 90 : 0))
                }
                .foregroundStyle(AppTheme.tertiaryText)
                .padding(10)
                .background(Color(.quaternarySystemFill))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .buttonStyle(.plain)

            if showScoringDetail {
                VStack(alignment: .leading, spacing: 4) {
                    Text("45% upvotes \u{00B7} 30% stars \u{00B7} 25% papers")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                    Text("Percentile rank across all organizations. Paper count uses diminishing returns so volume alone can't dominate.")
                        .font(.system(size: 11))
                }
                .foregroundStyle(AppTheme.secondaryText)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.quaternarySystemFill))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private var filterPeriodDescription: String {
        switch viewModel.selectedFilter {
        case .daily: return "today"
        case .weekly: return "this week"
        case .monthly:
            let f = DateFormatter(); f.dateFormat = "MMMM yyyy"
            var comps = DateComponents(); comps.year = viewModel.selectedYear; comps.month = viewModel.selectedMonth
            if let d = Calendar.current.date(from: comps) { return f.string(from: d) }
            return "this month"
        case .annually:
            return "in \(viewModel.selectedYear)"
        }
    }

    // MARK: - Content

    private var displayedOrganizations: [OrganizationSummary] {
        viewModel.searchOrganizations(orgSearchText)
    }

    @ViewBuilder
    private var contentSection: some View {
        if viewModel.isLoading && !viewModel.hasLoadedOnce {
            LoadingFeedView()
                .padding(.top, 4)
        } else if !viewModel.hasLoadedOnce && viewModel.organizations.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "building.2")
                    .font(.system(size: AppTheme.emptyIconSize))
                    .foregroundStyle(AppTheme.tertiaryText)
                Text("No organizations found")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppTheme.primaryText)
                Text("Pull down to refresh")
                    .font(.system(size: 14))
                    .foregroundStyle(AppTheme.tertiaryText)
            }
            .padding(40)
        } else {
            let orgs = displayedOrganizations
            ZStack {
                if orgs.isEmpty && !orgSearchText.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 28))
                            .foregroundStyle(AppTheme.tertiaryText)
                        Text("No matches for \"\(orgSearchText)\"")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    .padding(40)
                } else if orgs.isEmpty && viewModel.isLoading {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Loading organizations...")
                            .font(.system(size: 13))
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 40)
                } else {
                    LazyVStack(spacing: 8) {
                        ForEach(Array(orgs.enumerated()), id: \.element.id) { idx, org in
                            Button { selectedOrg = org } label: {
                                OrganizationCardView(summary: org, rank: idx + 1)
                            }
                            .buttonStyle(.plain)
                            .padding(.horizontal)
                            .accessibilityAddTraits(.isButton)
                        }
                    }
                    .padding(.bottom, 90)
                    .opacity(viewModel.isLoading ? 0.4 : 1.0)
                    .animation(.easeInOut(duration: 0.2), value: viewModel.isLoading)
                }

                if viewModel.isLoading && !orgs.isEmpty {
                    VStack(spacing: 8) {
                        ProgressView()
                            .scaleEffect(1.1)
                        Text("Updating...")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    .padding(.top, 60)
                }
            }
        }
    }

    // MARK: - Sort menu

    private var leaderboardSortMenu: some View {
        Menu {
            ForEach(LeaderboardSort.allCases) { opt in
                Button {
                    viewModel.changeSort(opt)
                } label: {
                    Label(opt.rawValue, systemImage: opt.icon)
                }
            }
        } label: {
            Image(systemName: "line.3.horizontal.decrease")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(AppTheme.primaryText)
                .frame(width: 32, height: 32)
                .background(Color(.quaternarySystemFill))
                .clipShape(Circle())
        }
        .accessibilityLabel("Sort leaderboard")
    }
}
