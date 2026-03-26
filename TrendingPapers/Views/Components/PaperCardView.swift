import SwiftUI

struct PaperCardView: View {
    let paper: Paper
    let rank: Int
    let isBookmarked: Bool
    let onBookmark: () -> Void
    var onOrganizationTap: ((String) -> Void)? = nil

    @State private var appeared = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                if let org = paper.organizationName {
                    Button {
                        onOrganizationTap?(org)
                    } label: {
                        Text(org)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(AppTheme.accent)
                            .lineLimit(1)
                    }
                    .buttonStyle(.plain)
                }

                if paper.organizationName != nil && !shortDate.isEmpty {
                    Circle()
                        .fill(AppTheme.tertiaryText)
                        .frame(width: 3, height: 3)
                }

                if !shortDate.isEmpty {
                    Text(shortDate)
                        .font(.system(size: 11))
                        .foregroundStyle(AppTheme.tertiaryText)
                }

                Spacer()

                rankLabel
            }

            Text(paper.title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(AppTheme.primaryText)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 12) {
                HStack(spacing: 3) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 11, weight: .bold))
                    Text("\(paper.upvotes)")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                }
                .foregroundStyle(AppTheme.upvoteColor)

                if paper.githubURL != nil {
                    if let stars = paper.githubStars, stars > 0 {
                        MiniTag(text: "\(AppTheme.formatCount(stars))", icon: "star.fill", color: AppTheme.starColor)
                    } else {
                        MiniTag(text: "Code", color: AppTheme.codeTagColor)
                    }
                }
                if let keyword = paper.keywords?.first {
                    MiniTag(text: keyword.camelCaseTag, color: AppTheme.paperTagColor)
                        .lineLimit(1)
                }

                if let comments = paper.commentCount, comments > 0 {
                    MiniTag(text: "\(comments)", icon: "bubble.left.fill", color: AppTheme.commentColor)
                }

                Spacer()

                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onBookmark()
                } label: {
                    Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                        .font(.system(size: 14))
                        .foregroundStyle(isBookmarked ? AppTheme.accent : AppTheme.tertiaryText)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isBookmarked ? "Remove bookmark" : "Save bookmark")
                .accessibilityHint("Saves this paper for later")
            }
        }
        .padding(12)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous))
        .shadow(color: AppTheme.cardShadowAdaptive, radius: 4, x: 0, y: 1)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 12)
        .onAppear {
            withAnimation(.easeOut(duration: 0.35).delay(Double(min(rank, 10)) * 0.04)) {
                appeared = true
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint("Opens paper details")
    }

    private var shortDate: String {
        let parts = paper.publishedDate.components(separatedBy: ", ")
        return parts.first ?? paper.publishedDate
    }


    private var accessibilitySummary: String {
        var parts: [String] = []
        if let org = paper.organizationName { parts.append(org) }
        parts.append(paper.title)
        parts.append("\(paper.upvotes) upvotes")
        if let stars = paper.githubStars, stars > 0 {
            parts.append("\(stars) GitHub stars")
        }
        if !shortDate.isEmpty {
            parts.append(shortDate)
        }
        return parts.joined(separator: ", ")
    }

    @ViewBuilder
    private var rankLabel: some View {
        if rank <= 3 {
            Text("#\(rank)")
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(rankColor)
                .clipShape(Capsule())
        } else {
            Text("#\(rank)")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(AppTheme.tertiaryText)
        }
    }

    private var rankColor: Color {
        switch rank {
        case 1: return AppTheme.rank1
        case 2: return AppTheme.rank2
        case 3: return AppTheme.rank3
        default: return .clear
        }
    }
}

private extension String {
    var camelCaseTag: String {
        lowercased()
            .split(separator: " ")
            .map { $0.prefix(1).uppercased() + $0.dropFirst() }
            .joined(separator: " ")
    }
}

struct MiniTag: View {
    let text: String
    var icon: String? = nil
    let color: Color

    var body: some View {
        HStack(spacing: 3) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 8, weight: .bold))
            }
            Text(text)
                .font(.system(size: 10, weight: .semibold))
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(color.opacity(AppTheme.tagBgOpacity))
        .foregroundStyle(color.opacity(AppTheme.tagFgOpacity))
        .clipShape(Capsule())
    }
}
