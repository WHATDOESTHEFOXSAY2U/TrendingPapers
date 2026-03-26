import SwiftUI
import PDFKit

struct PDFViewerView: View {
    let urlString: String
    let title: String

    @Environment(\.dismiss) private var dismiss
    @State private var isLoading = true
    @State private var loadError: String?
    @State private var pdfDocument: PDFDocument?
    private let service = HuggingFaceService.shared

    private var pdfURL: URL? { URL(string: urlString) }

    var body: some View {
        ZStack {
            if let pdfDocument {
                PDFKitView(document: pdfDocument)
                    .ignoresSafeArea(edges: .bottom)
            } else if let error = loadError {
                errorView(error)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if isLoading {
                loadingView
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationTitle("PDF")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Done") { dismiss() }
                    .accessibilityLabel("Close PDF")
            }
            ToolbarItem(placement: .topBarTrailing) {
                if let pdfURL {
                    HStack(spacing: 16) {
                        ShareLink("Share", item: pdfURL)
                            .accessibilityLabel("Share PDF")
                        Link(destination: pdfURL) {
                            Image(systemName: "safari")
                        }
                        .accessibilityLabel("Open PDF in Safari")
                    }
                }
            }
        }
        .task {
            await loadPDF()
        }
    }

    private var loadingView: some View {
        VStack(spacing: AppTheme.spacing16) {
            ProgressView()
            Text("Loading PDF...")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(AppTheme.secondaryText)
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(AppTheme.tertiaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
                .lineLimit(2)
        }
    }

    private func errorView(_ message: String) -> some View {
        VStack(spacing: AppTheme.spacing16) {
            Image(systemName: "doc.text.fill")
                .font(.system(size: AppTheme.emptyIconSize))
                .foregroundStyle(AppTheme.tertiaryText)

            Text("Could not load PDF")
                .font(.system(size: 17, weight: .semibold))

            Text(message)
                .font(.system(size: 14))
                .foregroundStyle(AppTheme.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            HStack(spacing: AppTheme.spacing12) {
                Button("Try Again") {
                    Task { await loadPDF() }
                }
                .buttonStyle(.borderedProminent)

                if let pdfURL {
                    Link("Open in Safari", destination: pdfURL)
                        .buttonStyle(.bordered)
                }
            }
        }
    }

    private func loadPDF() async {
        isLoading = true
        loadError = nil

        guard let url = pdfURL else {
            loadError = "Invalid PDF URL"
            isLoading = false
            return
        }

        do {
            pdfDocument = try await service.loadPDFDocument(from: url.absoluteString)
        } catch {
            loadError = error.localizedDescription
            AppLogger.pdf.error("Failed to load PDF: \(error.localizedDescription, privacy: .public)")
        }

        isLoading = false
    }
}

struct PDFKitView: UIViewRepresentable {
    let document: PDFDocument

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.document = document
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displayDirection = .vertical
        pdfView.backgroundColor = UIColor.systemBackground
        return pdfView
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        uiView.document = document
    }
}
