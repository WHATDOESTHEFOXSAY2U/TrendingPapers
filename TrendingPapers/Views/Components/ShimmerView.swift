import SwiftUI

struct ShimmerView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase: CGFloat = 0

    var body: some View {
        LinearGradient(
            gradient: Gradient(colors: [
                Color(.systemGray5),
                Color(.systemGray4),
                Color(.systemGray5),
            ]),
            startPoint: .init(x: phase - 1, y: 0.5),
            endPoint: .init(x: phase, y: 0.5)
        )
        .onAppear {
            guard !reduceMotion else {
                phase = 1
                return
            }

            withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) {
                phase = 2
            }
        }
    }
}

struct LoadingFeedView: View {
    var body: some View {
        VStack(spacing: 12) {
            ForEach(0..<6, id: \.self) { _ in
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        ShimmerView().frame(width: 70, height: 14).clipShape(Capsule())
                        Spacer()
                    }
                    ShimmerView().frame(height: 16).clipShape(RoundedRectangle(cornerRadius: 4))
                    ShimmerView().frame(height: 16).padding(.trailing, 80).clipShape(RoundedRectangle(cornerRadius: 4))
                    ShimmerView().frame(height: 12).padding(.trailing, 40).clipShape(RoundedRectangle(cornerRadius: 4))
                    HStack {
                        ShimmerView().frame(width: 50, height: 12).clipShape(Capsule())
                        ShimmerView().frame(width: 40, height: 12).clipShape(Capsule())
                        Spacer()
                    }
                }
                .padding(12)
                .background(AppTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous))
            }
        }
        .padding(.horizontal)
    }
}
