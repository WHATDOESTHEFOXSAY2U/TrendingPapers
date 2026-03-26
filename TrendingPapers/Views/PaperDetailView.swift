import SwiftUI

struct PaperDetailView: View {
    let paper: Paper
    let isBookmarked: Bool
    let onBookmark: () -> Void
    var onOrganizationTap: ((String) -> Void)? = nil
    var onAuthorTap: ((String) -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @State private var showPDF = false
    @State private var isDownloadingPDF = false
    @State private var downloadedPDFURL: URL?
    @State private var showPDFShare = false
    private let service = HuggingFaceService.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                hero
                content
            }
        }
        .background(AppTheme.pageBg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Close") { dismiss() }
                    .font(.system(size: 15))
                    .accessibilityLabel("Close paper details")
            }
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 14) {
                    Button(action: onBookmark) {
                        Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                            .foregroundStyle(isBookmarked ? AppTheme.accent : .primary)
                    }
                    .accessibilityLabel(isBookmarked ? "Remove bookmark" : "Save bookmark")

                    if let shareURL = URL(string: paper.huggingFaceURL) {
                        ShareLink(item: shareURL) {
                            Image(systemName: "square.and.arrow.up")
                        }
                        .accessibilityLabel("Share paper")
                    }
                }
            }
        }
        .sheet(isPresented: $showPDF) {
            if let url = paper.pdfURL {
                NavigationStack { PDFViewerView(urlString: url, title: paper.title) }
            }
        }
    }

    // MARK: - Hero

    private var hero: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 6) {
                if let org = paper.organizationName {
                    Button { onOrganizationTap?(org) } label: { pill(org) }
                        .buttonStyle(.plain)
                }
                pill(paper.publishedDate)
                Spacer()
            }

            Text(paper.title)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 16) {
                stat(icon: "arrow.up", value: "\(paper.upvotes)", label: "upvotes")
                if let sub = paper.submittedBy {
                    stat(icon: "person", value: sub, label: "submitted by")
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(.white)
        .background(AppTheme.heroGradient)
    }

    private func pill(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .medium))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(.white.opacity(0.18))
            .clipShape(Capsule())
    }

    private func stat(icon: String, value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .bold))
                Text(value)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
            }
            Text(label)
                .font(.system(size: 10))
                .opacity(0.7)
        }
    }

    // MARK: - Content

    private var content: some View {
        VStack(spacing: 14) {
            // Action buttons
            HStack(spacing: 10) {
                if paper.pdfURL != nil {
                    Button { showPDF = true } label: {
                        Label("Read PDF", systemImage: "doc.text.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(AppTheme.accent)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: AppTheme.inputRadius, style: .continuous))
                    }
                    .accessibilityHint("Opens the paper PDF")

                    Button {
                        Task { await downloadAndSharePDF() }
                    } label: {
                        HStack(spacing: 6) {
                            if isDownloadingPDF {
                                ProgressView()
                                    .scaleEffect(0.7)
                                    .tint(AppTheme.accent)
                            }
                            Label(
                                isDownloadingPDF ? "Downloading..." : "Share PDF",
                                systemImage: "paperplane.fill"
                            )
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.clear)
                        .foregroundStyle(AppTheme.accent)
                        .clipShape(RoundedRectangle(cornerRadius: AppTheme.inputRadius, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: AppTheme.inputRadius, style: .continuous)
                                .strokeBorder(AppTheme.accent.opacity(0.4), lineWidth: 1.5)
                        )
                    }
                    .disabled(isDownloadingPDF)
                    .accessibilityLabel("Share PDF file")
                    .sheet(isPresented: $showPDFShare) {
                        if let fileURL = downloadedPDFURL {
                            ShareSheet(items: [fileURL])
                        }
                    }
                }
            }
            .padding(.top, 16)

            if !paper.abstract.isEmpty {
                card {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Abstract")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(AppTheme.accent)

                        Text(paper.abstract)
                            .font(.system(size: 14))
                            .foregroundStyle(AppTheme.secondaryText)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .overlay(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(AppTheme.accent)
                        .frame(width: 3)
                        .padding(.vertical, 8)
                }
            }

            if let keywords = paper.keywords, !keywords.isEmpty {
                card {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Keywords")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(AppTheme.accent)

                        FlowLayout(spacing: 6) {
                            ForEach(keywords, id: \.self) { keyword in
                                Text(keyword)
                                    .font(.system(size: 11, weight: .semibold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(AppTheme.accent.opacity(AppTheme.tagBgOpacity))
                                    .foregroundStyle(AppTheme.accent.opacity(AppTheme.tagFgOpacity))
                                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            }
                        }
                    }
                }
            }

            // Authors
            if !paper.authors.isEmpty {
                card {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Authors")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(AppTheme.accent)

                        FlowLayout(spacing: 6) {
                            ForEach(Array(paper.authors.enumerated()), id: \.offset) { i, name in
                                Button { onAuthorTap?(name) } label: {
                                    Text(name)
                                        .font(.system(size: 12, weight: .medium))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(AppTheme.tagBg(for: i))
                                        .foregroundStyle(AppTheme.tagFg(for: i))
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }

            if hasAnyLink {
                card {
                    VStack(spacing: 6) {
                        if let url = paper.arxivURL.flatMap({ URL(string: $0) }) {
                            linkRow(icon: "doc.text", title: "arXiv", color: AppTheme.paperTagColor, url: url)
                        }
                        if let url = paper.githubURL.flatMap({ URL(string: $0) }) {
                            HStack(spacing: 6) {
                                linkRow(icon: "chevron.left.forwardslash.chevron.right", title: "GitHub", color: AppTheme.codeTagColor, url: url)
                                if let stars = paper.githubStars, stars > 0 {
                                    HStack(spacing: 3) {
                                        Image(systemName: "star.fill")
                                            .font(.system(size: 10, weight: .bold))
                                        Text(AppTheme.formatCount(stars))
                                            .font(.system(size: 12, weight: .bold, design: .rounded))
                                    }
                                    .foregroundStyle(AppTheme.starColor)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 6)
                                    .background(AppTheme.starColor.opacity(0.12))
                                    .clipShape(Capsule())
                                }
                            }
                        }
                        if let url = URL(string: paper.huggingFaceURL) {
                            linkRow(icon: "face.smiling", title: "Hugging Face", color: AppTheme.accent, url: url)
                        }
                    }
                }
            }

            Spacer(minLength: 30)
        }
        .padding(.horizontal, 16)
    }

    private var hasAnyLink: Bool {
        paper.arxivURL.flatMap({ URL(string: $0) }) != nil ||
        paper.githubURL.flatMap({ URL(string: $0) }) != nil ||
        URL(string: paper.huggingFaceURL) != nil
    }

    private func card<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        content()
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous))
            .shadow(color: AppTheme.cardShadowAdaptive, radius: 3, x: 0, y: 1)
    }

    private func downloadAndSharePDF() async {
        guard let pdfURLString = paper.pdfURL else { return }
        isDownloadingPDF = true
        do {
            let fileURL = try await service.downloadPDFFile(from: pdfURLString)
            downloadedPDFURL = fileURL
            showPDFShare = true
        } catch {
            AppLogger.pdf.error("Failed to download PDF for sharing: \(error.localizedDescription, privacy: .public)")
        }
        isDownloadingPDF = false
    }


    private func linkRow(icon: String, title: String, color: Color, url: URL) -> some View {
        Link(destination: url) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(color)
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(AppTheme.primaryText)

                Spacer()

                Image(systemName: "arrow.up.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(AppTheme.tertiaryText)
            }
            .padding(8)
            .background(Color(.quaternarySystemFill))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        layout(proposal: proposal, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let r = layout(proposal: proposal, subviews: subviews)
        for (i, pos) in r.positions.enumerated() {
            subviews[i].place(at: CGPoint(x: bounds.minX + pos.x, y: bounds.minY + pos.y),
                              proposal: ProposedViewSize(r.sizes[i]))
        }
    }

    private func layout(proposal: ProposedViewSize, subviews: Subviews) -> Result {
        let maxW = proposal.width ?? .infinity
        var positions: [CGPoint] = [], sizes: [CGSize] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0

        for sv in subviews {
            let s = sv.sizeThatFits(.unspecified)
            sizes.append(s)
            if x + s.width > maxW && x > 0 { x = 0; y += rowH + spacing; rowH = 0 }
            positions.append(CGPoint(x: x, y: y))
            rowH = max(rowH, s.height); x += s.width + spacing
        }
        return Result(size: CGSize(width: maxW, height: y + rowH), positions: positions, sizes: sizes)
    }

    struct Result { var size: CGSize; var positions: [CGPoint]; var sizes: [CGSize] }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
