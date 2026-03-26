import Foundation
import PDFKit

actor HuggingFaceService {
    static let shared = HuggingFaceService()

    private let session: URLSession
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static let tokenKey = "hf_api_token"

    private var apiToken: String? {
        UserDefaults.standard.string(forKey: Self.tokenKey).flatMap { $0.isEmpty ? nil : $0 }
            ?? ProcessInfo.processInfo.environment["HF_API_TOKEN"]
    }

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        self.session = URLSession(configuration: config)
    }

    func fetchDaily() async throws -> [Paper] {
        let calendar = Calendar.current
        let today = Date()
        var lastError: Error?

        for offset in 0..<4 {
            let date = calendar.date(byAdding: .day, value: -offset, to: today) ?? today
            let dateString = dateFormatter.string(from: date)

            do {
                let papers = try await fetchPapers(for: dateString)
                if !papers.isEmpty {
                    if offset > 0 {
                        AppLogger.network.notice("Daily feed fell back by \(offset) day(s)")
                    }
                    return papers
                }
            } catch {
                lastError = error
                AppLogger.network.error("Daily fetch failed for \(dateString, privacy: .public): \(error.localizedDescription, privacy: .public)")
            }
        }

        if let lastError {
            throw lastError
        }

        throw HFError.noData
    }

    func fetchWeekly() async throws -> [Paper] {
        try await fetchAggregate(for: Self.weekDateStrings(today: Date()))
    }

    func fetchMonth(year: Int, month: Int) async throws -> [Paper] {
        let dates = Self.monthDateStrings(year: year, month: month, today: Date())
        guard !dates.isEmpty else { throw HFError.noData }
        return try await fetchAggregate(for: dates)
    }

    func fetchYear(year: Int) async throws -> [Paper] {
        let dates = Self.yearDateStrings(year: year, today: Date())
        guard !dates.isEmpty else { throw HFError.noData }
        return try await fetchAggregate(for: dates, maxConcurrent: 3)
    }

    func loadPDFDocument(from urlString: String) async throws -> PDFDocument {
        let fileURL = try await downloadPDFFile(from: urlString)

        guard let document = PDFDocument(url: fileURL) else {
            throw HFError.decodingError
        }

        return document
    }

    func downloadPDFFile(from urlString: String) async throws -> URL {
        guard let url = URL(string: urlString) else {
            throw HFError.invalidURL
        }

        let (tempURL, response) = try await session.download(from: url)
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw HFError.serverError
        }

        let filename = url.lastPathComponent.hasSuffix(".pdf")
            ? url.lastPathComponent
            : "\(url.lastPathComponent).pdf"
        let destination = FileManager.default.temporaryDirectory.appendingPathComponent(filename)

        if FileManager.default.fileExists(atPath: destination.path) {
            try? FileManager.default.removeItem(at: destination)
        }
        try FileManager.default.moveItem(at: tempURL, to: destination)

        AppLogger.pdf.notice("Downloaded PDF to \(destination.lastPathComponent, privacy: .public)")
        return destination
    }

    private func fetchAggregate(for dateStrings: [String], maxConcurrent: Int = 4) async throws -> [Paper] {
        guard !dateStrings.isEmpty else { throw HFError.noData }

        var pending = Array(dateStrings)
        var mergedGroups: [[Paper]] = []
        var failures: [String] = []

        await withTaskGroup(of: (String, Result<[Paper], Error>).self) { group in
            for _ in 0..<min(maxConcurrent, pending.count) {
                let next = pending.removeFirst()
                group.addTask {
                    do {
                        return (next, .success(try await self.fetchPapers(for: next)))
                    } catch {
                        return (next, .failure(error))
                    }
                }
            }

            while let (dateString, result) = await group.next() {
                switch result {
                case .success(let papers):
                    mergedGroups.append(papers)
                case .failure(let error):
                    failures.append(dateString)
                    AppLogger.network.error("Aggregate fetch failed for \(dateString, privacy: .public): \(error.localizedDescription, privacy: .public)")
                }

                if !pending.isEmpty {
                    let next = pending.removeFirst()
                    group.addTask {
                        do {
                            return (next, .success(try await self.fetchPapers(for: next)))
                        } catch {
                            return (next, .failure(error))
                        }
                    }
                }
            }
        }

        let merged = Self.mergeUniquePapers(from: mergedGroups)
            .sorted { $0.upvotes > $1.upvotes }

        if merged.isEmpty {
            throw failures.isEmpty ? HFError.noData : HFError.partialFailure
        }

        if !failures.isEmpty {
            AppLogger.network.notice("Aggregate fetch completed with \(failures.count) failed day(s)")
        }

        return merged
    }

    private func fetchPapers(for dateString: String, retryCount: Int = 0) async throws -> [Paper] {
        let urlString = "https://huggingface.co/api/daily_papers?date=\(dateString)&limit=100"

        guard let url = URL(string: urlString) else { throw HFError.invalidURL }

        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token = apiToken, !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw HFError.serverError
        }

        if httpResponse.statusCode == 429 {
            guard retryCount < 3 else { throw HFError.rateLimited }
            let retryAfter = httpResponse.value(forHTTPHeaderField: "Retry-After")
                .flatMap(Double.init) ?? Double(2 << retryCount)
            let delay = min(retryAfter, 10.0)
            AppLogger.network.notice("Rate limited for \(dateString, privacy: .public), retrying in \(delay)s (attempt \(retryCount + 1))")
            try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            return try await fetchPapers(for: dateString, retryCount: retryCount + 1)
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw HFError.serverError
        }

        let papers = try Self.decodePapers(from: data)
        AppLogger.network.notice("Fetched \(papers.count) paper(s) for \(dateString, privacy: .public)")
        return papers
    }

    static func decodePapers(from data: Data) throws -> [Paper] {
        do {
            let entries = try JSONDecoder().decode([APIPaper].self, from: data)

            return entries.compactMap { entry in
                guard let paper = entry.paper, let id = paper.id else { return nil }

                let keywords = paper.ai_keywords?.isEmpty == false ? paper.ai_keywords : nil

                return Paper(
                    id: id,
                    title: entry.title ?? paper.title ?? "Untitled",
                    abstract: entry.summary ?? paper.summary ?? "",
                    authors: paper.authors?.compactMap(\.name) ?? [],
                    publishedDate: formatISO(entry.publishedAt ?? paper.publishedAt ?? ""),
                    upvotes: paper.upvotes ?? 0,
                    submittedBy: entry.submittedBy?.name ?? entry.submittedBy?.fullname,
                    organizationName: paper.organization?.fullname ?? paper.organization?.name,
                    organizationHandle: paper.organization?.name,
                    arxivURL: "https://arxiv.org/abs/\(id)",
                    githubURL: paper.githubRepo,
                    githubStars: paper.githubStars,
                    commentCount: entry.numComments,
                    keywords: keywords
                )
            }
        } catch {
            throw HFError.decodingError
        }
    }

    static func weekDateStrings(today: Date, calendar: Calendar = .current) -> [String] {
        let formatter = stableDateFormatter
        return (0..<7).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            return formatter.string(from: date)
        }
    }

    static func monthDateStrings(year: Int, month: Int, today: Date, calendar: Calendar = .current) -> [String] {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = 1

        guard let firstDay = calendar.date(from: components),
              let range = calendar.range(of: .day, in: .month, for: firstDay) else {
            return []
        }

        let formatter = stableDateFormatter
        return range.compactMap { day in
            components.day = day
            guard let date = calendar.date(from: components), date <= today else { return nil }
            return formatter.string(from: date)
        }
    }

    static func yearDateStrings(year: Int, today: Date, calendar: Calendar = .current) -> [String] {
        var allDates: [String] = []
        let maxMonth = year == calendar.component(.year, from: today)
            ? calendar.component(.month, from: today) : 12
        for m in 1...maxMonth {
            allDates.append(contentsOf: monthDateStrings(year: year, month: m, today: today, calendar: calendar))
        }
        return allDates
    }

    static func mergeUniquePapers(from groups: [[Paper]]) -> [Paper] {
        var seen = Set<String>()
        var merged: [Paper] = []

        for papers in groups {
            for paper in papers where !seen.contains(paper.id) {
                seen.insert(paper.id)
                merged.append(paper)
            }
        }

        return merged
    }

    private static let stableDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static func formatISO(_ value: String) -> String {
        for options: ISO8601DateFormatter.Options in [
            [.withInternetDateTime, .withFractionalSeconds],
            [.withInternetDateTime]
        ] {
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = options
            if let date = formatter.date(from: value) {
                let displayFormatter = DateFormatter()
                displayFormatter.dateFormat = "MMM d, yyyy"
                return displayFormatter.string(from: date)
            }
        }
        return value
    }

    enum HFError: LocalizedError {
        case invalidURL
        case serverError
        case decodingError
        case noData
        case partialFailure
        case rateLimited

        var errorDescription: String? {
            switch self {
            case .invalidURL:
                return "The paper source URL is invalid."
            case .serverError:
                return "Could not reach Hugging Face right now."
            case .decodingError:
                return "The paper feed changed format unexpectedly."
            case .noData:
                return "No papers were available for that time range."
            case .partialFailure:
                return "Some days could not be loaded. Showing the available papers."
            case .rateLimited:
                return "Too many requests. Please wait a moment and try again."
            }
        }
    }
}

private struct APIPaper: Codable {
    let paper: Detail?
    let publishedAt: String?
    let title: String?
    let summary: String?
    let submittedBy: Submitter?
    let numComments: Int?

    struct Detail: Codable {
        let id: String?
        let title: String?
        let summary: String?
        let publishedAt: String?
        let githubRepo: String?
        let upvotes: Int?
        let githubStars: Int?
        let ai_keywords: [String]?
        let authors: [Author]?
        let organization: Org?
    }

    struct Author: Codable { let name: String? }
    struct Submitter: Codable { let name: String?; let fullname: String? }
    struct Org: Codable { let name: String?; let fullname: String? }
}
