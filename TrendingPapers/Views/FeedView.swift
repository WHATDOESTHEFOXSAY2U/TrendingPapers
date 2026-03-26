import SwiftUI

struct FeedView: View {
    @EnvironmentObject var viewModel: PapersViewModel
    @State private var showSearch = false
    @State private var selectedPaper: Paper?
    @State private var selectedOrgSummary: OrganizationSummary?
    @State private var selectedAuthorName: String?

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
            .navigationTitle("Trending Papers")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        Button { showSearch = true } label: {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 15, weight: .medium))
                        }
                        .accessibilityLabel("Search current results")
                        .accessibilityHint(viewModel.searchScopeDescription)
                        SortToggle(selected: $viewModel.selectedSort) {
                            viewModel.changeSort($0)
                        }
                    }
                }
            }
            .sheet(isPresented: $showSearch) {
                SearchView(viewModel: viewModel)
            }
            .navigationDestination(item: $selectedPaper) { paper in
                PaperDetailView(
                    paper: paper,
                    isBookmarked: viewModel.isBookmarked(paper),
                    onBookmark: { viewModel.toggleBookmark(for: paper) },
                    onOrganizationTap: { orgName in navigateToOrg(orgName) },
                    onAuthorTap: { name in navigateToAuthor(name) }
                )
            }
            .navigationDestination(item: $selectedAuthorName) { name in
                AuthorProfileView(
                    authorName: name,
                    papers: viewModel.papers.filter { $0.authors.contains(name) },
                    isBookmarked: { viewModel.isBookmarked($0) },
                    onBookmark: { viewModel.toggleBookmark(for: $0) }
                )
            }
            .navigationDestination(item: $selectedOrgSummary) { org in
                OrganizationProfileView(
                    summary: org,
                    isBookmarked: { viewModel.isBookmarked($0) },
                    onBookmark: { viewModel.toggleBookmark(for: $0) },
                    initialFilter: viewModel.selectedFilter,
                    initialYear: viewModel.selectedYear,
                    initialMonth: viewModel.selectedMonth
                )
            }
            .task {
                if !viewModel.hasLoadedOnce { await viewModel.loadPapers() }
            }
        }
    }

    private var controlsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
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

            if !viewModel.filteredPapers.isEmpty && !viewModel.isLoading {
                StatsBarView(
                    count: viewModel.filteredPapers.count,
                    lastUpdatedText: viewModel.lastUpdatedText,
                    isCached: viewModel.isShowingCachedData
                )
            }
        }
    }

    @ViewBuilder
    private var contentSection: some View {
        if viewModel.isLoading && !viewModel.hasLoadedOnce {
            LoadingFeedView()
                .padding(.top, 4)
        } else if viewModel.isLoading && !viewModel.isRefreshing && viewModel.filteredPapers.isEmpty {
            HStack {
                ProgressView()
                    .scaleEffect(0.8)
                Text("Loading...")
                    .font(.system(size: 13))
                    .foregroundStyle(AppTheme.secondaryText)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 20)
        } else if !viewModel.isLoading && viewModel.filteredPapers.isEmpty {
            EmptyStateView(searchText: viewModel.searchText)
                .padding(.top, 30)
        } else {
            LazyVStack(spacing: 8) {
                ForEach(Array(viewModel.filteredPapers.enumerated()), id: \.element.id) { idx, paper in
                    Button { selectedPaper = paper } label: {
                        PaperCardView(
                            paper: paper,
                            rank: idx + 1,
                            isBookmarked: viewModel.isBookmarked(paper),
                            onBookmark: { viewModel.toggleBookmark(for: paper) },
                            onOrganizationTap: { orgName in navigateToOrg(orgName) }
                        )
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal)
                    .accessibilityAddTraits(.isButton)
                }
            }
            .padding(.bottom, 90)
        }
    }

    private func navigateToOrg(_ orgName: String) {
        let orgPapers = viewModel.papers.filter { $0.organizationName == orgName }
        guard !orgPapers.isEmpty else { return }
        let summaries = OrganizationAggregator.aggregate(orgPapers)
        selectedOrgSummary = summaries.first
    }

    private func navigateToAuthor(_ name: String) {
        selectedAuthorName = name
    }

}
