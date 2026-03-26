import Foundation

struct HTMLParser {

    static func parsePapers(from html: String) -> [Paper] {
        var papers: [Paper] = []

        let articlePattern = #"<article[^>]*class="[^"]*"[^>]*>([\s\S]*?)</article>"#
        guard let articleRegex = try? NSRegularExpression(pattern: articlePattern, options: []) else {
            return parseAlternate(from: html)
        }

        let articleMatches = articleRegex.matches(
            in: html,
            range: NSRange(html.startIndex..., in: html)
        )

        if articleMatches.isEmpty {
            return parseAlternate(from: html)
        }

        for match in articleMatches {
            guard let range = Range(match.range(at: 1), in: html) else { continue }
            let block = String(html[range])
            if let paper = parsePaperBlock(block) {
                papers.append(paper)
            }
        }

        return papers
    }

    private static func parsePaperBlock(_ block: String) -> Paper? {
        let title = extractTitle(from: block)
        guard !title.isEmpty else { return nil }

        let abstract = extractAbstract(from: block)
        let upvotes = extractUpvotes(from: block)
        let submitter = extractSubmitter(from: block)
        let (orgName, orgHandle) = extractOrganization(from: block)
        let date = extractDate(from: block)
        let authors = extractAuthors(from: block)
        let arxivURL = extractArxivURL(from: block)
        let githubURL = extractGitHubURL(from: block)
        let githubStars = extractGitHubStars(from: block)
        let paperID = extractPaperID(from: block) ?? UUID().uuidString

        return Paper(
            id: paperID,
            title: title,
            abstract: abstract,
            authors: authors,
            publishedDate: date,
            upvotes: upvotes,
            submittedBy: submitter,
            organizationName: orgName,
            organizationHandle: orgHandle,
            arxivURL: arxivURL,
            githubURL: githubURL,
            githubStars: githubStars,
            commentCount: nil,
            keywords: nil
        )
    }

    private static func extractTitle(from block: String) -> String {
        let patterns = [
            #"<h3[^>]*>([\s\S]*?)</h3>"#,
            #"class="[^"]*line-clamp[^"]*"[^>]*>([\s\S]*?)</"#,
        ]
        for pattern in patterns {
            if let match = firstMatch(pattern: pattern, in: block, group: 1) {
                let cleaned = match.strippingHTML().trimmingCharacters(in: .whitespacesAndNewlines)
                if !cleaned.isEmpty { return cleaned }
            }
        }
        return ""
    }

    private static func extractAbstract(from block: String) -> String {
        let patterns = [
            #"<p[^>]*class="[^"]*"[^>]*>([\s\S]*?)</p>"#,
            #"<p>([\s\S]*?)</p>"#,
        ]
        for pattern in patterns {
            if let match = firstMatch(pattern: pattern, in: block, group: 1) {
                let cleaned = match.strippingHTML().trimmingCharacters(in: .whitespacesAndNewlines)
                if cleaned.count > 50 { return cleaned }
            }
        }
        return ""
    }

    private static func extractUpvotes(from block: String) -> Int {
        let patterns = [
            #"Upvote\s*(\d+)"#,
            #"(?:upvote|likes?)[^\d]*(\d+)"#,
        ]
        for pattern in patterns {
            if let match = firstMatch(pattern: pattern, in: block, group: 1),
               let count = Int(match) {
                return count
            }
        }
        return 0
    }

    private static func extractSubmitter(from block: String) -> String? {
        let pattern = #"Submitted by[^>]*>[\s\S]*?(?:@|/)?(\w+)"#
        return firstMatch(pattern: pattern, in: block, group: 1)
    }

    private static func extractOrganization(from block: String) -> (String?, String?) {
        let pattern = #"<span[^>]*>([^<]+)</span>\s*·"#
        if let name = firstMatch(pattern: pattern, in: block, group: 1) {
            let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
            if !cleaned.isEmpty && !cleaned.contains("author") {
                return (cleaned, nil)
            }
        }
        return (nil, nil)
    }

    private static func extractDate(from block: String) -> String {
        let patterns = [
            #"Published on\s+([\w\s,]+\d{4})"#,
            #"·\s*((?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)\s+\d{1,2},?\s*\d{4})"#,
        ]
        for pattern in patterns {
            if let match = firstMatch(pattern: pattern, in: block, group: 1) {
                return match.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return "Recent"
    }

    private static func extractAuthors(from block: String) -> [String] {
        let pattern = #"(\d+)\s*authors?"#
        if let match = firstMatch(pattern: pattern, in: block, group: 1),
           let count = Int(match) {
            return (1...min(count, 3)).map { "Author \($0)" } + (count > 3 ? ["et al."] : [])
        }
        return []
    }

    private static func extractArxivURL(from block: String) -> String? {
        let pattern = #"href="(https?://arxiv\.org/abs/[^"]+)""#
        return firstMatch(pattern: pattern, in: block, group: 1)
    }

    private static func extractGitHubURL(from block: String) -> String? {
        let pattern = #"href="(https?://github\.com/[^"]+)""#
        return firstMatch(pattern: pattern, in: block, group: 1)
    }

    private static func extractGitHubStars(from block: String) -> Int? {
        let pattern = #"GitHub\s*[\s\S]*?([\d.]+k?)"#
        if let match = firstMatch(pattern: pattern, in: block, group: 1) {
            let cleaned = match.lowercased().trimmingCharacters(in: .whitespaces)
            if cleaned.hasSuffix("k") {
                if let num = Double(cleaned.dropLast()) { return Int(num * 1000) }
            }
            return Int(Double(cleaned) ?? 0)
        }
        return nil
    }

    private static func extractPaperID(from block: String) -> String? {
        let patterns = [
            #"/papers/(\d{4}\.\d{4,5})"#,
            #"arxiv\.org/abs/(\d{4}\.\d{4,5})"#,
        ]
        for pattern in patterns {
            if let match = firstMatch(pattern: pattern, in: block, group: 1) {
                return match
            }
        }
        return nil
    }

    private static func parseAlternate(from html: String) -> [Paper] {
        var papers: [Paper] = []

        let h3Pattern = #"<h3[^>]*>([\s\S]*?)</h3>"#
        guard let h3Regex = try? NSRegularExpression(pattern: h3Pattern, options: []) else {
            return papers
        }

        let matches = h3Regex.matches(in: html, range: NSRange(html.startIndex..., in: html))

        for (index, match) in matches.enumerated() {
            guard let range = Range(match.range(at: 1), in: html) else { continue }
            let titleHTML = String(html[range])
            let title = titleHTML.strippingHTML().trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty else { continue }

            let endIdx = html.index(range.upperBound, offsetBy: min(3000, html.distance(from: range.upperBound, to: html.endIndex)))
            let contextBlock = String(html[range.lowerBound..<endIdx])

            let abstract = extractAbstract(from: contextBlock)
            let upvotes = extractUpvotes(from: contextBlock)
            let date = extractDate(from: contextBlock)
            let arxivURL = extractArxivURL(from: contextBlock)
            let githubURL = extractGitHubURL(from: contextBlock)
            let githubStars = extractGitHubStars(from: contextBlock)
            let paperID = extractPaperID(from: contextBlock) ?? "paper-\(index)"

            papers.append(Paper(
                id: paperID,
                title: title,
                abstract: abstract,
                authors: [],
                publishedDate: date,
                upvotes: upvotes,
                submittedBy: nil,
                organizationName: nil,
                organizationHandle: nil,
                arxivURL: arxivURL,
                githubURL: githubURL,
                githubStars: githubStars,
                commentCount: nil,
                keywords: nil
            ))
        }

        var seen = Set<String>()
        return papers.filter { paper in
            let key = paper.title.lowercased()
            if seen.contains(key) { return false }
            seen.insert(key)
            return true
        }
    }

    private static func firstMatch(pattern: String, in text: String, group: Int) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }
        guard let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              match.numberOfRanges > group,
              let range = Range(match.range(at: group), in: text) else {
            return nil
        }
        return String(text[range])
    }
}

extension String {
    func strippingHTML() -> String {
        guard let data = self.data(using: .utf8) else { return self }
        let pattern = "<[^>]+>"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { return self }
        let range = NSRange(location: 0, length: data.count)
        let result = regex.stringByReplacingMatches(in: self, options: [], range: range, withTemplate: " ")
        return result
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
