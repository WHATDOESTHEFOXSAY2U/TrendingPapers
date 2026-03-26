import SwiftUI

struct StatsBarView: View {
    let count: Int
    let lastUpdatedText: String?
    var isCached: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Text("\(count)")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.primaryText)
                Text("papers")
                    .font(.system(size: 13))
                    .foregroundStyle(AppTheme.secondaryText)
                Spacer()
            }

            HStack(spacing: 4) {
                Text("Source: Hugging Face")
                if let lastUpdatedText {
                    Text("•")
                    Text(lastUpdatedText)
                }
                if isCached {
                    Text("•")
                    HStack(spacing: 4) {
                        Circle().fill(Color.orange).frame(width: 5, height: 5)
                        Text("Cached")
                            .fontWeight(.medium)
                    }
                }
            }
            .font(.system(size: 11))
            .foregroundStyle(AppTheme.tertiaryText)
        }
    }
}

struct EmptyStateView: View {
    let searchText: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: searchText.isEmpty ? "text.page" : "magnifyingglass")
                .font(.system(size: AppTheme.emptyIconSize))
                .foregroundStyle(AppTheme.tertiaryText)

            Text(searchText.isEmpty ? "No papers found" : "No results")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(AppTheme.primaryText)

            Text(searchText.isEmpty
                 ? "Pull down to refresh"
                 : "Try different search terms")
                .font(.system(size: 14))
                .foregroundStyle(AppTheme.tertiaryText)
        }
        .padding(40)
    }
}

struct ErrorBanner: View {
    let message: String
    var icon: String = "wifi.slash"
    let onRetry: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(.orange)
                .font(.system(size: 14))

            Text(message)
                .font(.system(size: 13))
                .foregroundStyle(AppTheme.secondaryText)
                .lineLimit(2)

            Spacer()

            Button("Retry") { onRetry() }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(AppTheme.accent)
        }
        .padding(12)
        .background(Color.orange.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.inputRadius, style: .continuous))
    }
}
