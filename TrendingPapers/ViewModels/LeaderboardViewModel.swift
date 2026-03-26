import Foundation
import SwiftUI

@MainActor
final class LeaderboardViewModel: ObservableObject {
    @Published var organizations: [OrganizationSummary] = []
    @Published var selectedFilter: TimeFilter = .weekly
    @Published var selectedSort: LeaderboardSort = .impact
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var hasLoadedOnce = false

    @Published var selectedMonth: Int
    @Published var selectedYear: Int

    private let service = HuggingFaceService.shared
    private var currentLoadTask: Task<Void, Never>?
    private var activeRequestID = UUID()
    private var allPapers: [Paper] = []

    init() {
        let cal = Calendar.current
        let now = Date()
        selectedMonth = cal.component(.month, from: now)
        selectedYear = cal.component(.year, from: now)
    }

    func loadIfNeeded() async {
        guard !hasLoadedOnce else { return }
        await load()
    }

    func refresh() async {
        await load()
    }

    func changeFilter(_ filter: TimeFilter) {
        guard filter != selectedFilter else { return }
        selectedFilter = filter
        clearAndReload()
    }

    func changeMonth(year: Int, month: Int) {
        selectedYear = year
        selectedMonth = month
        clearAndReload()
    }

    func changeYear(_ year: Int) {
        guard year != selectedYear else { return }
        selectedYear = year
        clearAndReload()
    }

    private func clearAndReload() {
        organizations = []
        allPapers = []
        scheduleLoad()
    }

    func changeSort(_ sort: LeaderboardSort) {
        selectedSort = sort
        recomputeRankings()
    }

    private func scheduleLoad() {
        currentLoadTask?.cancel()
        let id = beginRequest()
        let filter = selectedFilter
        let year = selectedYear
        let month = selectedMonth
        currentLoadTask = Task { [weak self] in
            await self?.performLoad(filter: filter, year: year, month: month, requestID: id)
        }
    }

    private func load() async {
        currentLoadTask?.cancel()
        let id = beginRequest()
        await performLoad(filter: selectedFilter, year: selectedYear, month: selectedMonth, requestID: id)
    }

    private func beginRequest() -> UUID {
        let id = UUID()
        activeRequestID = id
        return id
    }

    private func performLoad(filter: TimeFilter, year: Int, month: Int, requestID: UUID) async {
        isLoading = true
        errorMessage = nil

        defer {
            if requestID == activeRequestID { isLoading = false }
        }

        do {
            let papers: [Paper]
            switch filter {
            case .daily:   papers = try await service.fetchDaily()
            case .weekly:  papers = try await service.fetchWeekly()
            case .monthly: papers = try await service.fetchMonth(year: year, month: month)
            case .annually: papers = try await service.fetchYear(year: year)
            }

            guard !Task.isCancelled, requestID == activeRequestID else { return }

            allPapers = papers
            recomputeRankings()
            hasLoadedOnce = true
        } catch {
            guard !Task.isCancelled, requestID == activeRequestID else { return }
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Failed to load leaderboard data."
        }
    }

    func searchOrganizations(_ query: String) -> [OrganizationSummary] {
        guard !query.isEmpty else { return organizations }
        let lower = query.lowercased()
        return organizations.filter { $0.name.lowercased().contains(lower) }
    }

    private func recomputeRankings() {
        let summaries = OrganizationAggregator.aggregate(allPapers)
        organizations = OrganizationAggregator.sorted(summaries, by: selectedSort)
    }
}
