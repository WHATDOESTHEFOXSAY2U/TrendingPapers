import SwiftUI

struct AuthorProfileView: View {
    let authorName: String
    let papers: [Paper]
    let isBookmarked: (Paper) -> Bool
    let onBookmark: (Paper) -> Void

    @State private var selectedSort: SortOption = .upvotes
    @State private var selectedPaper: Paper?

    private var totalUpvotes: Int { papers.reduce(0) { $0 + $1.upvotes } }
    private var totalStars: Int { papers.compactMap(\.githubStars).reduce(0, +) }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                hero
                controls
                papersList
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
                onBookmark: { onBookmark(paper) }
            )
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Text(String(authorName.prefix(1)).uppercased())
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .frame(width: 44, height: 44)
                    .background(.white.opacity(0.25))
                    .clipShape(Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.3), lineWidth: 1.5))

                Text(authorName)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .lineLimit(2)
            }

            HStack(spacing: 16) {
                statItem(value: "\(papers.count)", label: "papers", icon: "doc.fill")
                statItem(value: "\(totalUpvotes)", label: "upvotes", icon: "arrow.up")
                statItem(value: AppTheme.formatCount(totalStars), label: "stars", icon: "star.fill")
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(.white)
        .background(AppTheme.heroGradientWarm)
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
        var result = papers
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
        let f = DateFormatter(); f.dateFormat = "MMM d, yyyy"
        return (f.date(from: a) ?? .distantPast) > (f.date(from: b) ?? .distantPast)
    }

}
