import SwiftUI

struct OrganizationCardView: View {
    let summary: OrganizationSummary
    let rank: Int

    @State private var appeared = false

    var body: some View {
        HStack(spacing: 12) {
            rankBadge

            VStack(alignment: .leading, spacing: 6) {
                Text(summary.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppTheme.primaryText)
                    .lineLimit(1)

                HStack(spacing: 10) {
                    miniStat(icon: "doc.fill", value: "\(summary.paperCount)", tint: AppTheme.secondaryText)
                    miniStat(icon: "arrow.up", value: "\(summary.medianUpvotes)", label: "med", tint: AppTheme.upvoteColor)
                    miniStat(icon: "star.fill", value: AppTheme.formatCount(summary.totalStars), tint: AppTheme.starColor)
                }
            }

            Spacer()

            impactBadge
        }
        .padding(12)
        .background(
            ZStack {
                AppTheme.cardBackground
                if rank <= 3 {
                    rankColor.opacity(0.07)
                }
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                .strokeBorder(rank <= 3 ? rankColor.opacity(0.25) : .clear, lineWidth: 1)
        )
        .shadow(color: AppTheme.cardShadowAdaptive, radius: 4, x: 0, y: 1)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 12)
        .onAppear {
            withAnimation(.easeOut(duration: 0.35).delay(Double(min(rank, 10)) * 0.04)) {
                appeared = true
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(summary.name), rank \(rank), \(summary.paperCount) papers, impact score \(Int(summary.impactScore))")
    }

    @ViewBuilder
    private var rankBadge: some View {
        if rank <= 3 {
            Text("#\(rank)")
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(rankColor)
                .clipShape(Circle())
        } else {
            Text("#\(rank)")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(AppTheme.tertiaryText)
                .frame(width: 32, height: 32)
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

    private var impactBadge: some View {
        VStack(spacing: 1) {
            Text("\(Int(summary.impactScore))")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(AppTheme.accent)
            Text("/100")
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(AppTheme.secondaryText)
        }
        .frame(width: 52)
    }

    private func miniStat(icon: String, value: String, label: String? = nil, tint: Color = AppTheme.secondaryText) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(tint)
            if let label {
                Text("\(value) \(label)")
                    .font(.system(size: 11, weight: .medium))
            } else {
                Text(value)
                    .font(.system(size: 11, weight: .medium))
            }
        }
        .foregroundStyle(AppTheme.secondaryText)
    }

}
