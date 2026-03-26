import Foundation
import SwiftUI

@MainActor
final class PapersViewModel: ObservableObject {
    @Published var papers: [Paper] = []
    @Published var filteredPapers: [Paper] = []
    @Published var selectedFilter: TimeFilter = .daily
    @Published var selectedSort: SortOption = .upvotes
    @Published var isLoading = false
    @Published var isRefreshing = false
    @Published var errorMessage: String?
    @Published var searchText = ""
    @Published var searchSort: SortOption?
    @Published var bookmarkedIDs: Set<String> = []
    @Published var hasLoadedOnce = false
    @Published var lastUpdatedAt: Date?
    @Published var isShowingCachedData = false

    // Monthly picker state
    @Published var selectedMonth: Int
    @Published var selectedYear: Int

    private let service = HuggingFaceService.shared
    static let bookmarkIDsKey = "bm_ids"
    static let bookmarkDataKey = "bm_data"
    private let feedCachePrefix = "feed_cache_v1_"
    private let lastUpdatedPrefix = "feed_updated_v1_"
    private var currentLoadTask: Task<Void, Never>?
    private var activeRequestID = UUID()
    private var storedBookmarks: [Paper] = []

    init() {
        let cal = Calendar.current
        let now = Date()
        selectedMonth = cal.component(.month, from: now)
        selectedYear = cal.component(.year, from: now)
        loadBookmarkIDs()
        loadSavedBookmarks()
    }

    // MARK: - Data fetching

    func loadPapers() async {
        currentLoadTask?.cancel()
        let requestID = beginRequest()
        await performLoad(for: currentQuery, requestID: requestID)
    }

    func refresh() async {
        isRefreshing = true
        defer { isRefreshing = false }
        await loadPapers()
    }

    func refreshIfStale(thresholdMinutes: Double = 30) async {
        guard hasLoadedOnce else { return }
        guard let lastUpdatedAt else {
            await refresh()
            return
        }
        if Date().timeIntervalSince(lastUpdatedAt) > thresholdMinutes * 60 {
            await refresh()
        }
    }

    func changeFilter(_ filter: TimeFilter) {
        guard filter != selectedFilter else { return }
        selectedFilter = filter
        scheduleLoad()
    }

    func changeMonth(year: Int, month: Int) {
        selectedYear = year
        selectedMonth = month
        scheduleLoad()
    }

    func changeYear(_ year: Int) {
        selectedYear = year
        scheduleLoad()
    }

    func changeSort(_ sort: SortOption) {
        selectedSort = sort
        applyFilters()
    }

    func updateSearch(_ text: String) {
        searchText = text
        applyFilters()
    }

    func updateSearchSort(_ sort: SortOption?) {
        searchSort = sort
        applyFilters()
    }

    var searchScopeDescription: String {
        switch selectedFilter {
        case .daily:
            return "Searches papers loaded for Today."
        case .weekly:
            return "Searches papers loaded for This Week."
        case .monthly:
            let formatter = DateFormatter()
            formatter.dateFormat = "LLLL yyyy"
            var comps = DateComponents()
            comps.year = selectedYear
            comps.month = selectedMonth
            comps.day = 1
            let monthText = Calendar.current.date(from: comps).map(formatter.string(from:)) ?? "selected month"
            return "Searches papers loaded for \(monthText)."
        case .annually:
            return "Searches papers loaded for \(selectedYear)."
        }
    }

    var lastUpdatedText: String? {
        guard let lastUpdatedAt else { return nil }
        let elapsed = Date().timeIntervalSince(lastUpdatedAt)
        if elapsed < 60 {
            return "Updated just now"
        }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return "Updated \(formatter.localizedString(for: lastUpdatedAt, relativeTo: Date()))"
    }

    private var currentQuery: FeedQuery {
        FeedQuery(filter: selectedFilter, year: selectedYear, month: selectedMonth)
    }

    private func beginRequest() -> UUID {
        let id = UUID()
        activeRequestID = id
        return id
    }

    private func scheduleLoad() {
        currentLoadTask?.cancel()
        let requestID = beginRequest()
        let query = currentQuery
        currentLoadTask = Task { [weak self] in
            await self?.performLoad(for: query, requestID: requestID)
        }
    }

    private func performLoad(for query: FeedQuery, requestID: UUID) async {
        isLoading = true
        errorMessage = nil

        defer {
            if requestID == activeRequestID {
                isLoading = false
            }
        }

        do {
            let fetched = try await fetchPapers(for: query)
            guard !Task.isCancelled, requestID == activeRequestID else { return }

            papers = fetched
            persistCachedPapers(fetched, for: query)
            lastUpdatedAt = Date()
            isShowingCachedData = false
            applyFilters()
            hasLoadedOnce = true
            AppLogger.state.notice("Loaded \(fetched.count) paper(s) for \(query.cacheKey, privacy: .public)")
        } catch {
            guard !Task.isCancelled, requestID == activeRequestID else { return }

            if let cached = loadCachedPapers(for: query), !cached.isEmpty {
                papers = cached
                lastUpdatedAt = loadCachedTimestamp(for: query)
                isShowingCachedData = true
                applyFilters()
                errorMessage = "Showing cached results. \(friendlyErrorMessage(for: error))"
                AppLogger.state.error("Using cached papers for \(query.cacheKey, privacy: .public) due to \(error.localizedDescription, privacy: .public)")
            } else {
                papers = []
                filteredPapers = []
                errorMessage = friendlyErrorMessage(for: error)
                AppLogger.state.error("Load failed for \(query.cacheKey, privacy: .public): \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    private func fetchPapers(for query: FeedQuery) async throws -> [Paper] {
        switch query.filter {
        case .daily:
            return try await service.fetchDaily()
        case .weekly:
            return try await service.fetchWeekly()
        case .monthly:
            return try await service.fetchMonth(year: query.year, month: query.month)
        case .annually:
            return try await service.fetchYear(year: query.year)
        }
    }

    private func friendlyErrorMessage(for error: Error) -> String {
        if let localized = (error as? LocalizedError)?.errorDescription {
            return localized
        }
        return "Something went wrong while loading papers."
    }

    private func persistCachedPapers(_ papers: [Paper], for query: FeedQuery) {
        guard let data = try? JSONEncoder().encode(papers) else { return }
        UserDefaults.standard.set(data, forKey: feedCachePrefix + query.cacheKey)
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: lastUpdatedPrefix + query.cacheKey)
    }

    private func loadCachedPapers(for query: FeedQuery) -> [Paper]? {
        guard let data = UserDefaults.standard.data(forKey: feedCachePrefix + query.cacheKey),
              let papers = try? JSONDecoder().decode([Paper].self, from: data) else {
            return nil
        }
        return papers
    }

    private func loadCachedTimestamp(for query: FeedQuery) -> Date? {
        let ts = UserDefaults.standard.double(forKey: lastUpdatedPrefix + query.cacheKey)
        return ts > 0 ? Date(timeIntervalSince1970: ts) : nil
    }

    // MARK: - Filtering / sorting

    private func applyFilters() {
        var result = papers

        if !searchText.isEmpty {
            let words = searchText.lowercased()
                .split(separator: " ")
                .map(String.init)
                .filter { !$0.isEmpty }

            if !words.isEmpty {
                result = result.filter { paper in
                    let searchable = paperSearchableText(paper)
                    return words.allSatisfy { searchable.contains($0) }
                }

                if searchSort == nil {
                    result = rankByRelevance(result, words: words)
                }
            }
        }

        let sortBy = searchSort ?? selectedSort
        switch sortBy {
        case .upvotes:
            result.sort { $0.upvotes > $1.upvotes }
        case .newest:
            result.sort { compareDates($0.publishedDate, $1.publishedDate) }
        case .stars:
            result.sort { ($0.githubStars ?? 0) > ($1.githubStars ?? 0) }
        }

        filteredPapers = result
    }

    private func paperSearchableText(_ paper: Paper) -> String {
        var parts = [
            paper.title.lowercased(),
            paper.abstract.lowercased(),
            paper.authors.joined(separator: " ").lowercased()
        ]
        if let org = paper.organizationName { parts.append(org.lowercased()) }
        if let kw = paper.keywords { parts.append(kw.joined(separator: " ").lowercased()) }
        if let sub = paper.submittedBy { parts.append(sub.lowercased()) }
        return parts.joined(separator: " ")
    }

    private func rankByRelevance(_ papers: [Paper], words: [String]) -> [Paper] {
        papers.sorted { a, b in
            relevanceScore(a, words: words) > relevanceScore(b, words: words)
        }
    }

    private func relevanceScore(_ paper: Paper, words: [String]) -> Int {
        var score = 0
        let title = paper.title.lowercased()
        let keywords = (paper.keywords ?? []).joined(separator: " ").lowercased()

        for word in words {
            if title.contains(word) { score += 10 }
            if keywords.contains(word) { score += 5 }
            if paper.organizationName?.lowercased().contains(word) == true { score += 3 }
        }

        score += min(paper.upvotes / 20, 5)
        return score
    }

    private func compareDates(_ a: String, _ b: String) -> Bool {
        let f = DateFormatter(); f.dateFormat = "MMM d, yyyy"
        return (f.date(from: a) ?? .distantPast) > (f.date(from: b) ?? .distantPast)
    }

    // MARK: - Bookmarks

    func toggleBookmark(for paper: Paper) {
        if bookmarkedIDs.contains(paper.id) {
            bookmarkedIDs.remove(paper.id)
            removeSavedPaper(paper)
        } else {
            bookmarkedIDs.insert(paper.id)
            addSavedPaper(paper)
        }
        persistIDs()
    }

    func isBookmarked(_ paper: Paper) -> Bool { bookmarkedIDs.contains(paper.id) }

    var bookmarkedPapers: [Paper] {
        storedBookmarks.filter { bookmarkedIDs.contains($0.id) }
    }

    private func loadBookmarkIDs() {
        guard let d = UserDefaults.standard.data(forKey: Self.bookmarkIDsKey),
              let ids = try? JSONDecoder().decode(Set<String>.self, from: d) else { return }
        bookmarkedIDs = ids
    }
    private func persistIDs() {
        if let d = try? JSONEncoder().encode(bookmarkedIDs) {
            UserDefaults.standard.set(d, forKey: Self.bookmarkIDsKey)
        }
    }
    private func addSavedPaper(_ p: Paper) {
        guard !storedBookmarks.contains(where: { $0.id == p.id }) else { return }
        storedBookmarks.append(p)
        persistSavedBookmarks()
        AppLogger.bookmarks.notice("Bookmarked paper \(p.id, privacy: .public)")
    }
    private func removeSavedPaper(_ p: Paper) {
        storedBookmarks.removeAll { $0.id == p.id }
        persistSavedBookmarks()
        AppLogger.bookmarks.notice("Removed bookmark \(p.id, privacy: .public)")
    }

    private func loadSavedBookmarks() {
        guard let d = UserDefaults.standard.data(forKey: Self.bookmarkDataKey),
              let list = try? JSONDecoder().decode([Paper].self, from: d) else {
            storedBookmarks = []
            return
        }
        storedBookmarks = list
    }

    private func persistSavedBookmarks() {
        if let d = try? JSONEncoder().encode(storedBookmarks) {
            UserDefaults.standard.set(d, forKey: Self.bookmarkDataKey)
        }
    }
}

private struct FeedQuery: Equatable {
    let filter: TimeFilter
    let year: Int
    let month: Int

    var cacheKey: String {
        switch filter {
        case .daily:
            return "daily"
        case .weekly:
            return "weekly"
        case .monthly:
            return "monthly_\(year)_\(month)"
        case .annually:
            return "annually_\(year)"
        }
    }
}
