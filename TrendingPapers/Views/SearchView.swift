import SwiftUI

struct SearchView: View {
    @ObservedObject var viewModel: PapersViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var localSearch = ""
    @State private var selectedSort: SortOption?
    @FocusState private var focused: Bool
    @State private var selectedPaper: Paper?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchBar
                    .padding(.horizontal)
                    .padding(.top, 8)

                if localSearch.isEmpty {
                    placeholder
                } else {
                    results
                }
            }
            .background(AppTheme.pageBg)
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.system(size: 15))
                }
            }
            .navigationDestination(item: $selectedPaper) { paper in
                PaperDetailView(
                    paper: paper,
                    isBookmarked: viewModel.isBookmarked(paper),
                    onBookmark: { viewModel.toggleBookmark(for: paper) }
                )
            }
            .onAppear { focused = true }
            .onChange(of: localSearch) { _, v in viewModel.updateSearch(v) }
            .onChange(of: selectedSort) { _, v in viewModel.updateSearchSort(v) }
            .onDisappear {
                viewModel.updateSearch("")
                viewModel.updateSearchSort(nil)
            }
        }
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14))
                .foregroundStyle(AppTheme.tertiaryText)

            TextField("Search papers, authors, topics...", text: $localSearch)
                .font(.system(size: 15))
                .focused($focused)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)

            if !localSearch.isEmpty {
                Button { localSearch = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(AppTheme.tertiaryText)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(10)
        .background(Color(.quaternarySystemFill))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.inputRadius, style: .continuous))
    }

    // MARK: - Placeholder

    private var placeholder: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "sparkle.magnifyingglass")
                .font(.system(size: AppTheme.emptyIconSize))
                .foregroundStyle(AppTheme.accent.opacity(0.3))
            Text("Search titles, abstracts, keywords, authors")
                .font(.system(size: 14))
                .foregroundStyle(AppTheme.tertiaryText)
            Text(viewModel.searchScopeDescription)
                .font(.system(size: 12))
                .foregroundStyle(AppTheme.tertiaryText)

            Text("Tip: use multiple words to narrow results")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(AppTheme.accent.opacity(0.5))
                .padding(.top, 2)

            VStack(spacing: 6) {
                suggestion("small language model")
                suggestion("video generation")
                suggestion("attention mechanism")
                suggestion("multimodal agent")
            }
            .padding(.top, 6)
            Spacer()
        }
    }

    private func suggestion(_ text: String) -> some View {
        Button { localSearch = text } label: {
            HStack {
                Text(text)
                    .font(.system(size: 13))
                    .foregroundStyle(AppTheme.secondaryText)
                Spacer()
                Image(systemName: "arrow.up.left")
                    .font(.system(size: 10))
                    .foregroundStyle(AppTheme.tertiaryText)
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(Color(.quaternarySystemFill))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .padding(.horizontal, 32)
    }

    // MARK: - Results

    private var results: some View {
        VStack(spacing: 0) {
            if !viewModel.filteredPapers.isEmpty {
                resultsHeader
            }

            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(viewModel.filteredPapers) { paper in
                        Button { selectedPaper = paper } label: {
                            searchResultCard(paper)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Open \(paper.title)")
                    }

                    if viewModel.filteredPapers.isEmpty {
                        EmptyStateView(searchText: localSearch).padding(.top, 30)
                    }
                }
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
        }
    }

    private var resultsHeader: some View {
        HStack(spacing: 8) {
            Text("\(viewModel.filteredPapers.count)")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(AppTheme.primaryText)
            Text("result\(viewModel.filteredPapers.count == 1 ? "" : "s")")
                .font(.system(size: 13))
                .foregroundStyle(AppTheme.secondaryText)

            Spacer()

            sortPicker
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    private var sortPicker: some View {
        Menu {
            Button {
                selectedSort = nil
            } label: {
                Label("Relevance", systemImage: "sparkles")
            }
            Divider()
            ForEach(SortOption.allCases) { opt in
                Button {
                    selectedSort = opt
                } label: {
                    Label(opt.rawValue, systemImage: opt.icon)
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: selectedSort == nil ? "sparkles" : selectedSort!.icon)
                    .font(.system(size: 11, weight: .semibold))
                Text(selectedSort?.rawValue ?? "Relevance")
                    .font(.system(size: 12, weight: .medium))
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .bold))
            }
            .foregroundStyle(AppTheme.accent)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(AppTheme.accent.opacity(0.1))
            .clipShape(Capsule())
        }
    }

    // MARK: - Result Card

    private func searchResultCard(_ paper: Paper) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                if let org = paper.organizationName {
                    Text(org)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(AppTheme.accent)
                        .lineLimit(1)
                }
                Text(paper.publishedDate)
                    .font(.system(size: 10))
                    .foregroundStyle(AppTheme.tertiaryText)
                    .lineLimit(1)
                Spacer()
            }

            Text(paper.title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppTheme.primaryText)
                .lineLimit(3)
                .frame(maxWidth: .infinity, alignment: .leading)

            if !paper.authors.isEmpty {
                Text(paper.authors.prefix(3).joined(separator: ", ") +
                     (paper.authors.count > 3 ? " +\(paper.authors.count - 3)" : ""))
                    .font(.system(size: 11))
                    .foregroundStyle(AppTheme.tertiaryText)
                    .lineLimit(1)
            }

            HStack(spacing: 10) {
                HStack(spacing: 3) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 9, weight: .bold))
                    Text("\(paper.upvotes)")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                }
                .foregroundStyle(AppTheme.upvoteColor)

                if let stars = paper.githubStars, stars > 0 {
                    HStack(spacing: 3) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 9, weight: .bold))
                        Text(AppTheme.formatCount(stars))
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(AppTheme.starColor)
                }

                if let comments = paper.commentCount, comments > 0 {
                    HStack(spacing: 3) {
                        Image(systemName: "bubble.left.fill")
                            .font(.system(size: 9, weight: .bold))
                        Text("\(comments)")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(AppTheme.commentColor)
                }

                Spacer()

                if let kw = paper.keywords?.first {
                    Text(kw)
                        .font(.system(size: 10, weight: .medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(AppTheme.accent.opacity(AppTheme.tagBgOpacity))
                        .foregroundStyle(AppTheme.accent.opacity(AppTheme.tagFgOpacity))
                        .clipShape(Capsule())
                        .lineLimit(1)
                }
            }
        }
        .padding(12)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous))
        .shadow(color: AppTheme.cardShadowAdaptive, radius: 2, x: 0, y: 1)
    }
}
