import SwiftUI

enum AppTheme {
    static let accent = Color(red: 0.36, green: 0.31, blue: 0.87)
    static let accentLight = Color(red: 0.48, green: 0.44, blue: 0.91)

    static let cardBackground = Color(.secondarySystemGroupedBackground)
    static let pageBg = Color(.systemGroupedBackground)

    static let primaryText = Color(.label)
    static let secondaryText = Color(.secondaryLabel)
    static let tertiaryText = Color(.tertiaryLabel)

    static let upvoteColor = Color(red: 0.85, green: 0.55, blue: 0.1)
    static let codeTagColor = Color(red: 0.18, green: 0.56, blue: 0.53)
    static let commentColor = Color(red: 0.30, green: 0.50, blue: 0.78)
    static let starColor = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 1.0, green: 0.84, blue: 0.15, alpha: 1)
            : UIColor(red: 0.82, green: 0.68, blue: 0.08, alpha: 1)
    })
    static let paperTagColor = accent

    // MARK: - Tag opacities (tuned for dark + light)
    static let tagBgOpacity: Double = 0.12
    static let tagFgOpacity: Double = 0.85

    static let accentDeep = Color(red: 0.26, green: 0.22, blue: 0.72)
    private static let warmDeep = Color(red: 0.42, green: 0.22, blue: 0.62)
    private static let warmMid = Color(red: 0.55, green: 0.30, blue: 0.72)
    private static let warmLight = Color(red: 0.65, green: 0.40, blue: 0.80)
    private static let coolDeep = Color(red: 0.16, green: 0.20, blue: 0.58)
    private static let coolMid = Color(red: 0.22, green: 0.30, blue: 0.72)
    private static let coolLight = Color(red: 0.34, green: 0.42, blue: 0.82)

    static let heroGradient = LinearGradient(
        colors: [accentDeep, accent, accentLight],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let heroGradientWarm = LinearGradient(
        colors: [warmDeep, warmMid, warmLight],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let heroGradientCool = LinearGradient(
        colors: [coolDeep, coolMid, coolLight],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // MARK: - Radii
    static let cardRadius: CGFloat = 14
    static let inputRadius: CGFloat = 10

    // MARK: - Shadows
    static let cardShadow = Color.black.opacity(0.06)
    static let cardShadowDark = Color.black.opacity(0.18)
    static let cardShadowAdaptive = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor.black.withAlphaComponent(0.28)
            : UIColor.black.withAlphaComponent(0.08)
    })

    // MARK: - Spacing
    static let spacing4: CGFloat = 4
    static let spacing8: CGFloat = 8
    static let spacing12: CGFloat = 12
    static let spacing16: CGFloat = 16

    // MARK: - Empty state
    static let emptyIconSize: CGFloat = 40

    // MARK: - Rank badge colors (gold / silver / bronze) -- adaptive for light/dark
    static let rank1 = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 1.0, green: 0.84, blue: 0.0, alpha: 1)
            : UIColor(red: 0.90, green: 0.72, blue: 0.08, alpha: 1)
    })
    static let rank2 = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.62, green: 0.68, blue: 0.84, alpha: 1)
            : UIColor(red: 0.50, green: 0.56, blue: 0.72, alpha: 1)
    })
    static let rank3 = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.90, green: 0.64, blue: 0.30, alpha: 1)
            : UIColor(red: 0.76, green: 0.50, blue: 0.22, alpha: 1)
    })

    // MARK: - Formatting

    static func formatCount(_ count: Int) -> String {
        if count >= 1000 {
            let k = Double(count) / 1000.0
            return k.truncatingRemainder(dividingBy: 1) == 0
                ? "\(Int(k))k" : String(format: "%.1fk", k)
        }
        return "\(count)"
    }

    // MARK: - Author tag colors
    static func tagBg(for i: Int) -> Color {
        [Color.blue, .purple, .green, .orange, .pink][i % 5].opacity(tagBgOpacity)
    }

    static func tagFg(for i: Int) -> Color {
        [Color.blue, .purple, .green, .orange, .pink][i % 5].opacity(tagFgOpacity)
    }
}
