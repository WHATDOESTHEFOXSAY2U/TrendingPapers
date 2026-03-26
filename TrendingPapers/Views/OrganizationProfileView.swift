import SwiftUI

struct OrganizationProfileView: View {
    let summary: OrganizationSummary
    let isBookmarked: (Paper) -> Bool
    let onBookmark: (Paper) -> Void
    var initialFilter: TimeFilter = .weekly
    var initialYear: Int = Calendar.current.component(.year, from: Date())
    var initialMonth: Int = Calendar.current.component(.month, from: Date())

    @State private var currentSummary: OrganizationSummary?
    @State private var selectedFilter: TimeFilter?
    @State private var selectedYear: Int?
    @State private var selectedMonth: Int?
    @State private var isLoadingMore = false
    @State private var errorMessage: String?
    @State private var selectedSort: SortOption = .upvotes
    @State private var selectedPaper: Paper?
    @State private var selectedAuthorName: String?

    private let service = HuggingFaceService.shared

    private var activeSummary: OrganizationSummary {
        currentSummary ?? summary
    }

    private var activeFilter: TimeFilter {
        selectedFilter ?? initialFilter
    }

    private var activeYear: Int {
        selectedYear ?? initialYear
    }

    private var activeMonth: Int {
        selectedMonth ?? initialMonth
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                hero

                if let error = errorMessage {
                    ErrorBanner(message: error, icon: "exclamationmark.triangle") {
                        errorMessage = nil
                        Task { await loadPapers(filter: activeFilter, year: activeYear, month: activeMonth) }
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
                }

                filterSection
                controls
                ZStack {
                    papersList
                        .opacity(isLoadingMore ? 0.4 : 1.0)
                        .animation(.easeInOut(duration: 0.2), value: isLoadingMore)

                    if isLoadingMore {
                        HStack(spacing: 8) {
                            ProgressView().scaleEffect(0.8)
                            Text("Loading papers...")
                                .font(.system(size: 13))
                                .foregroundStyle(AppTheme.secondaryText)
                        }
                        .padding(.vertical, 20)
                    }
                }
            }
        }
        .background(AppTheme.pageBg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .navigationDestination(item: $selectedPaper) { paper in
            PaperDetailView(
                paper: paper,
                isBookmarked: isBookmarked(paper),
                onBookmark: { onBookmark(paper) },
                onAuthorTap: { name in selectedAuthorName = name }
            )
        }
        .navigationDestination(item: $selectedAuthorName) { name in
            AuthorProfileView(
                authorName: name,
                papers: activeSummary.papers.filter { $0.authors.contains(name) },
                isBookmarked: isBookmarked,
                onBookmark: onBookmark
            )
        }
    }

    // MARK: - Hero

    private var hero: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Text(String(activeSummary.name.prefix(1)).uppercased())
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .frame(width: 48, height: 48)
                    .background(
                        LinearGradient(
                            colors: [.white.opacity(0.25), .white.opacity(0.1)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(Circle())

                Text(activeSummary.name)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .lineLimit(2)
            }

            HStack(spacing: 14) {
                statItem(value: "\(activeSummary.paperCount)", label: "papers", icon: "doc.fill")
                statItem(value: "\(activeSummary.medianUpvotes)", label: "med. upvotes", icon: "arrow.up")
                statItem(value: AppTheme.formatCount(activeSummary.totalStars), label: "stars", icon: "star.fill")
                statItem(value: "\(Int(activeSummary.impactScore))/100", label: "impact", icon: "bolt.fill")
            }

            if let url = activeSummary.huggingFaceURL {
                Link(destination: url) {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 10, weight: .bold))
                        Text("View on Hugging Face")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.white.opacity(0.25))
                    .clipShape(Capsule())
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(.white)
        .background(AppTheme.heroGradientCool)
    }

    private func statItem(value: String, label: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .bold))
                Text(value)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
            }
            Text(label)
                .font(.system(size: 10))
                .opacity(0.7)
        }
    }

    // MARK: - Filter

    private var filterBinding: Binding<TimeFilter> {
        Binding(
            get: { activeFilter },
            set: { _ in }
        )
    }

    private var yearBinding: Binding<Int> {
        Binding(
            get: { activeYear },
            set: { _ in }
        )
    }

    private var monthBinding: Binding<Int> {
        Binding(
            get: { activeMonth },
            set: { _ in }
        )
    }

    private var filterSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            FilterBarView(selectedFilter: filterBinding) { newFilter in
                guard newFilter != activeFilter else { return }
                selectedFilter = newFilter
                Task { await loadPapers(filter: newFilter, year: activeYear, month: activeMonth) }
            }

            if activeFilter == .monthly {
                MonthPickerBar(year: yearBinding, month: monthBinding) { year, month in
                    selectedYear = year
                    selectedMonth = month
                    Task { await loadPapers(filter: .monthly, year: year, month: month) }
                }
            }

            if activeFilter == .annually {
                YearPickerBar(selectedYear: activeYear) { year in
                    selectedYear = year
                    Task { await loadPapers(filter: .annually, year: year, month: activeMonth) }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
    }

    // MARK: - Controls

    private var controls: some View {
        HStack {
            Text("\(sortedPapers.count) papers")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(AppTheme.secondaryText)
            Spacer()
            Picker("Sort", selection: $selectedSort) {
                ForEach(SortOption.allCases) { option in
                    Label(option.rawValue, systemImage: option.icon).tag(option)
                }
            }
            .pickerStyle(.menu)
            .tint(AppTheme.accent)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // MARK: - Papers

    private var papersList: some View {
        LazyVStack(spacing: 8) {
            ForEach(Array(sortedPapers.enumerated()), id: \.element.id) { idx, paper in
                Button { selectedPaper = paper } label: {
                    PaperCardView(
                        paper: paper,
                        rank: idx + 1,
                        isBookmarked: isBookmarked(paper),
                        onBookmark: { onBookmark(paper) }
                    )
                }
                .buttonStyle(.plain)
                .padding(.horizontal)
            }
        }
        .padding(.bottom, 90)
    }

    private var sortedPapers: [Paper] {
        var result = activeSummary.papers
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

    // MARK: - Data loading

    private func loadPapers(filter: TimeFilter, year: Int, month: Int) async {
        isLoadingMore = true
        defer { isLoadingMore = false }

        do {
            let papers: [Paper]
            switch filter {
            case .daily:    papers = try await service.fetchDaily()
            case .weekly:   papers = try await service.fetchWeekly()
            case .monthly:  papers = try await service.fetchMonth(year: year, month: month)
            case .annually: papers = try await service.fetchYear(year: year)
            }

            let orgPapers = papers.filter { $0.organizationName == summary.name }
            guard !orgPapers.isEmpty else {
                currentSummary = OrganizationSummary(
                    name: summary.name, handle: summary.handle,
                    paperCount: 0, totalUpvotes: 0, medianUpvotes: 0,
                    totalStars: 0, medianStars: 0, impactScore: 0, papers: []
                )
                return
            }

            let summaries = OrganizationAggregator.aggregate(orgPapers)
            currentSummary = summaries.first
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Could not load papers for this period."
        }
    }

    private func compareDates(_ a: String, _ b: String) -> Bool {
        let f = DateFormatter(); f.dateFormat = "MMM d, yyyy"
        return (f.date(from: a) ?? .distantPast) > (f.date(from: b) ?? .distantPast)
    }

}
