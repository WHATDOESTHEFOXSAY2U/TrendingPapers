import Foundation

struct Paper: Identifiable, Codable, Equatable, Hashable {
    let id: String
    let title: String
    let abstract: String
    let authors: [String]
    let publishedDate: String
    let upvotes: Int
    let submittedBy: String?
    let organizationName: String?
    let organizationHandle: String?
    let arxivURL: String?
    let githubURL: String?
    let githubStars: Int?
    let commentCount: Int?
    let keywords: [String]?

    var arxivID: String? {
        guard let url = arxivURL else { return nil }
        return url.components(separatedBy: "/").last
    }

    var pdfURL: String? {
        guard let arxivID else { return nil }
        return "https://arxiv.org/pdf/\(arxivID).pdf"
    }

    var huggingFaceURL: String {
        "https://huggingface.co/papers/\(id)"
    }
}

enum TimeFilter: String, CaseIterable, Identifiable {
    case daily = "Today"
    case weekly = "This Week"
    case monthly = "Monthly"
    case annually = "Annually"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .daily: return "sun.max.fill"
        case .weekly: return "calendar"
        case .monthly: return "calendar.badge.clock"
        case .annually: return "calendar.badge.checkmark"
        }
    }
}

enum SortOption: String, CaseIterable, Identifiable {
    case upvotes = "Top"
    case newest = "Newest"
    case stars = "Most Stars"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .upvotes: return "arrow.up.heart.fill"
        case .newest: return "clock.fill"
        case .stars: return "star.fill"
        }
    }
}
