import SwiftUI

struct BookmarksView: View {
    @ObservedObject var viewModel: PapersViewModel
    @State private var searchText = ""
    @State private var selectedSort: SortOption = .newest
    @State private var selectedPaper: Paper?
    @State private var selectedOrgSummary: OrganizationSummary?
    @State private var selectedAuthorName: String?

    var body: some View {
        NavigationStack {
            Group {
                if filteredBookmarks.isEmpty && searchText.isEmpty {
                    VStack(spacing: 16) {
                        Spacer()
                        ZStack {
                            Circle()
                                .fill(AppTheme.accent.opacity(0.08))
                                .frame(width: 88, height: 88)
                            Image(systemName: "bookmark.fill")
                                .font(.system(size: 32))
                                .foregroundStyle(AppTheme.accent.opacity(0.4))
                        }
                        Text("No Saved Papers")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                        Text("When you find a paper you love, tap the bookmark icon to save it here for quick access.")
                            .font(.system(size: 14))
                            .foregroundStyle(AppTheme.secondaryText)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                            .lineSpacing(3)
                        Spacer()
                    }
                } else {
                    VStack(spacing: 0) {
                        controls

                        ScrollView {
                            LazyVStack(spacing: 8) {
                                ForEach(Array(filteredBookmarks.enumerated()), id: \.element.id) { i, paper in
                                    Button { selectedPaper = paper } label: {
                                        PaperCardView(
                                            paper: paper, rank: i + 1,
                                            isBookmarked: true,
                                            onBookmark: { viewModel.toggleBookmark(for: paper) }
                                        )
                                    }
                                    .buttonStyle(.plain)
                                    .padding(.horizontal)
                                    .accessibilityAddTraits(.isButton)
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            withAnimation { viewModel.toggleBookmark(for: paper) }
                                        } label: {
                                            Label("Remove Bookmark", systemImage: "bookmark.slash.fill")
                                        }
                                    }
                                }

                                if filteredBookmarks.isEmpty {
                                    EmptyStateView(searchText: searchText)
                                        .padding(.top, 30)
                                }
                            }
                            .padding(.top, 8)
                            .padding(.bottom, 90)
                        }
                    }
                }
            }
            .background(AppTheme.pageBg)
            .navigationTitle("Saved")
            .navigationDestination(item: $selectedPaper) { paper in
                PaperDetailView(
                    paper: paper,
                    isBookmarked: viewModel.isBookmarked(paper),
                    onBookmark: { viewModel.toggleBookmark(for: paper) },
                    onOrganizationTap: { orgName in navigateToOrg(orgName) },
                    onAuthorTap: { name in selectedAuthorName = name }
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
                    onBookmark: { viewModel.toggleBookmark(for: $0) }
                )
            }
        }
    }

    private func navigateToOrg(_ orgName: String) {
        let orgPapers = viewModel.bookmarkedPapers.filter { $0.organizationName == orgName }
        guard !orgPapers.isEmpty else { return }
        let summaries = OrganizationAggregator.aggregate(orgPapers)
        selectedOrgSummary = summaries.first
    }

    private var controls: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 13))
                        .foregroundStyle(AppTheme.tertiaryText)

                    TextField("Search saved papers...", text: $searchText)
                        .font(.system(size: 14))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(AppTheme.tertiaryText)
                        }
                        .accessibilityLabel("Clear bookmark search")
                    }
                }
                .padding(10)
                .background(Color(.quaternarySystemFill))
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.inputRadius, style: .continuous))

                SortToggle(selected: $selectedSort) { selectedSort = $0 }
            }

            Text("\(filteredBookmarks.count) saved paper\(filteredBookmarks.count == 1 ? "" : "s")")
                .font(.system(size: 12))
                .foregroundStyle(AppTheme.tertiaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal)
        .padding(.top, 10)
    }

    private var filteredBookmarks: [Paper] {
        let query = searchText.lowercased()
        var result = viewModel.bookmarkedPapers.filter {
            query.isEmpty ||
            $0.title.lowercased().contains(query) ||
            $0.abstract.lowercased().contains(query) ||
            $0.organizationName?.lowercased().contains(query) == true
        }

        switch selectedSort {
        case .upvotes:
            result.sort { $0.upvotes > $1.upvotes }
        case .newest:
            result.sort { compareDates($0.publishedDate, $1.publishedDate) }
        case .stars:
            result.sort { ($0.githubStars ?? 0) > ($1.githubStars ?? 0) }
        }

        return result
    }

    private func compareDates(_ a: String, _ b: String) -> Bool {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy"
        return (formatter.date(from: a) ?? .distantPast) > (formatter.date(from: b) ?? .distantPast)
    }
}
