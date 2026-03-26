import Foundation

struct OrganizationSummary: Identifiable, Equatable, Hashable {
    let name: String
    let handle: String?
    var paperCount: Int
    var totalUpvotes: Int
    var medianUpvotes: Int
    var totalStars: Int
    var medianStars: Int
    var impactScore: Double
    var papers: [Paper]

    var id: String { name }

    var huggingFaceURL: URL? {
        guard let handle else { return nil }
        return URL(string: "https://huggingface.co/\(handle)")
    }
}

enum LeaderboardSort: String, CaseIterable, Identifiable {
    case impact = "Impact"
    case papers = "Papers"
    case upvotes = "Upvotes"
    case stars = "Stars"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .impact: return "trophy.fill"
        case .papers: return "doc.fill"
        case .upvotes: return "arrow.up.heart.fill"
        case .stars: return "star.fill"
        }
    }
}

enum OrganizationAggregator {

    /// Build summaries from a flat list of papers, excluding papers with no org.
    /// Impact score is 0–100 based on percentile ranking across three dimensions:
    ///   45% median upvotes (quality per paper)
    ///   30% total stars (real-world utility)
    ///   25% log(1+papers) (productivity with diminishing returns)
    static func aggregate(_ papers: [Paper]) -> [OrganizationSummary] {
        var grouped: [String: (handle: String?, papers: [Paper])] = [:]

        for paper in papers {
            guard let orgName = paper.organizationName, !orgName.isEmpty else { continue }
            var entry = grouped[orgName] ?? (handle: paper.organizationHandle, papers: [])
            entry.papers.append(paper)
            if entry.handle == nil, let h = paper.organizationHandle { entry.handle = h }
            grouped[orgName] = entry
        }

        struct RawOrg {
            let name: String
            let handle: String?
            let papers: [Paper]
            let paperCount: Int
            let totalUpvotes: Int
            let medianUpvotes: Int
            let totalStars: Int
            let medianStars: Int
            let logPapers: Double
        }

        let raw: [RawOrg] = grouped.map { name, value in
            let upvotes = value.papers.map(\.upvotes).sorted()
            let stars = value.papers.compactMap(\.githubStars).sorted()
            let count = value.papers.count
            return RawOrg(
                name: name,
                handle: value.handle,
                papers: value.papers,
                paperCount: count,
                totalUpvotes: upvotes.reduce(0, +),
                medianUpvotes: median(upvotes),
                totalStars: stars.reduce(0, +),
                medianStars: median(stars),
                logPapers: log(1.0 + Double(count))
            )
        }

        guard !raw.isEmpty else { return [] }

        let upPctls = percentileRanks(raw.map { Double($0.medianUpvotes) })
        let starPctls = percentileRanks(raw.map { Double($0.totalStars) })
        let paperPctls = percentileRanks(raw.map { $0.logPapers })

        return raw.enumerated().map { i, org in
            let score = upPctls[i] * 0.45 + starPctls[i] * 0.30 + paperPctls[i] * 0.25
            let clamped = max(1.0, min(100.0, score))

            return OrganizationSummary(
                name: org.name,
                handle: org.handle,
                paperCount: org.paperCount,
                totalUpvotes: org.totalUpvotes,
                medianUpvotes: org.medianUpvotes,
                totalStars: org.totalStars,
                medianStars: org.medianStars,
                impactScore: clamped,
                papers: org.papers
            )
        }
    }

    static func sorted(_ summaries: [OrganizationSummary], by sort: LeaderboardSort) -> [OrganizationSummary] {
        switch sort {
        case .impact:  return summaries.sorted { $0.impactScore > $1.impactScore }
        case .papers:  return summaries.sorted { $0.paperCount > $1.paperCount }
        case .upvotes: return summaries.sorted { $0.totalUpvotes > $1.totalUpvotes }
        case .stars:   return summaries.sorted { $0.totalStars > $1.totalStars }
        }
    }

    /// Percentile ranks (0–100) with tie-averaging.
    private static func percentileRanks(_ values: [Double]) -> [Double] {
        let n = values.count
        guard n > 1 else { return values.map { _ in 50.0 } }

        let indexed = values.enumerated().sorted { $0.element < $1.element }
        var ranks = [Double](repeating: 0, count: n)

        var i = 0
        while i < indexed.count {
            var j = i
            while j < indexed.count && indexed[j].element == indexed[i].element { j += 1 }
            let avgRank = Double(i + j - 1) / 2.0
            for k in i..<j {
                ranks[indexed[k].offset] = avgRank / Double(n - 1) * 100.0
            }
            i = j
        }
        return ranks
    }

    private static func median(_ values: [Int]) -> Int {
        guard !values.isEmpty else { return 0 }
        let s = values.sorted()
        let mid = s.count / 2
        return s.count.isMultiple(of: 2) ? (s[mid - 1] + s[mid]) / 2 : s[mid]
    }
}
