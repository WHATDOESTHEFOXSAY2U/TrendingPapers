import Foundation
import os

enum AppLogger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.papers.TrendingPapers"

    static let app = Logger(subsystem: subsystem, category: "App")
    static let network = Logger(subsystem: subsystem, category: "Network")
    static let state = Logger(subsystem: subsystem, category: "State")
    static let bookmarks = Logger(subsystem: subsystem, category: "Bookmarks")
    static let pdf = Logger(subsystem: subsystem, category: "PDF")
}
