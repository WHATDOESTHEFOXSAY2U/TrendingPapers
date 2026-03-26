import XCTest
@testable import TrendingPapers

final class TrendingPapersTests: XCTestCase {
    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: PapersViewModel.bookmarkIDsKey)
        UserDefaults.standard.removeObject(forKey: PapersViewModel.bookmarkDataKey)
        super.tearDown()
    }

    func testDecodePapersExtractsGitHubStars() throws {
        let json = """
        [
          {
            "paper": {
              "id": "2603.15031",
              "title": "Attention Residuals",
              "summary": "A paper summary",
              "publishedAt": "2026-03-16T09:32:21.000Z",
              "upvotes": 105,
              "githubRepo": "https://github.com/MoonshotAI/Attention-Residuals",
              "githubStars": 1934,
              "authors": [{ "name": "Kimi Team" }],
              "organization": { "name": "moonshotai", "fullname": "Moonshot AI" }
            },
            "publishedAt": "2026-03-16T05:32:21.000Z",
            "title": "Attention Residuals",
            "summary": "A paper summary",
            "submittedBy": { "name": "taesiri", "fullname": "taesiri" }
          }
        ]
        """.data(using: .utf8)!

        let papers = try HuggingFaceService.decodePapers(from: json)

        XCTAssertEqual(papers.count, 1)
        XCTAssertEqual(papers.first?.githubStars, 1934)
        XCTAssertEqual(papers.first?.organizationName, "Moonshot AI")
    }

    func testWeekDateStringsReturnsSevenDates() {
        let calendar = Calendar(identifier: .gregorian)
        let today = calendar.date(from: DateComponents(year: 2026, month: 3, day: 19))!

        let dates = HuggingFaceService.weekDateStrings(today: today, calendar: calendar)

        XCTAssertEqual(dates.count, 7)
        XCTAssertEqual(dates.first, "2026-03-19")
        XCTAssertEqual(dates.last, "2026-03-13")
    }

    func testMonthDateStringsClampsFutureDates() {
        let calendar = Calendar(identifier: .gregorian)
        let today = calendar.date(from: DateComponents(year: 2026, month: 3, day: 19))!

        let dates = HuggingFaceService.monthDateStrings(year: 2026, month: 3, today: today, calendar: calendar)

        XCTAssertEqual(dates.first, "2026-03-01")
        XCTAssertEqual(dates.last, "2026-03-19")
        XCTAssertEqual(dates.count, 19)
    }

    @MainActor
    func testViewModelSortsByGitHubStars() {
        let viewModel = PapersViewModel()
        viewModel.papers = [
            Paper(id: "1", title: "Low", abstract: "", authors: [], publishedDate: "Mar 1, 2026", upvotes: 10, submittedBy: nil, organizationName: nil, organizationHandle: nil, arxivURL: nil, githubURL: "https://github.com/a", githubStars: 50, commentCount: nil, keywords: nil),
            Paper(id: "2", title: "High", abstract: "", authors: [], publishedDate: "Mar 2, 2026", upvotes: 5, submittedBy: nil, organizationName: nil, organizationHandle: nil, arxivURL: nil, githubURL: "https://github.com/b", githubStars: 500, commentCount: nil, keywords: nil)
        ]

        viewModel.changeSort(.stars)

        XCTAssertEqual(viewModel.filteredPapers.first?.id, "2")
    }

    @MainActor
    func testBookmarkTogglePersistsPaper() {
        let viewModel = PapersViewModel()
        let paper = Paper(id: "persist", title: "Persisted", abstract: "", authors: [], publishedDate: "Mar 1, 2026", upvotes: 1, submittedBy: nil, organizationName: nil, organizationHandle: nil, arxivURL: nil, githubURL: nil, githubStars: nil, commentCount: nil, keywords: nil)

        viewModel.toggleBookmark(for: paper)

        XCTAssertTrue(viewModel.isBookmarked(paper))
        XCTAssertEqual(viewModel.bookmarkedPapers.first?.id, "persist")
    }
}
