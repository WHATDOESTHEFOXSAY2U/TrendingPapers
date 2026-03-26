<p align="center">
  <img src="TrendingPapers/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="120" style="border-radius: 22px;" alt="Trending Papers icon" />
</p>

<h1 align="center">Trending Papers</h1>

<p align="center">
  <strong>Discover the most influential AI research, ranked daily by the community.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-iOS%2017%2B-blue?style=flat-square" alt="Platform" />
  <img src="https://img.shields.io/badge/swift-5.9-orange?style=flat-square" alt="Swift" />
  <img src="https://img.shields.io/badge/framework-SwiftUI-purple?style=flat-square" alt="SwiftUI" />
  <img src="https://img.shields.io/badge/source-Hugging%20Face-yellow?style=flat-square" alt="Hugging Face" />
</p>

---

<p align="center">
  <img src="screenshots/01_onboarding.png" width="220" alt="Onboarding" />
  &nbsp;&nbsp;
  <img src="screenshots/02_trending_feed.png" width="220" alt="Trending Feed" />
  &nbsp;&nbsp;
  <img src="screenshots/03_organization_profile.png" width="220" alt="Organization Profile" />
</p>

---

## What is Trending Papers?

Trending Papers brings the best of [Hugging Face Daily Papers](https://huggingface.co/papers) to your iPhone. Browse today's top-voted research, explore which organizations and authors are driving the field forward, and save papers for offline reading -- all in a native, fast, beautiful iOS experience.

## Features

**Trending Feed** -- Browse papers ranked by community upvotes. Filter by today, this week, monthly, or annually. Sort by upvotes, newest, or GitHub stars.

**Organization Leaderboard** -- See which research labs are most influential in a given time period. Organizations are ranked by a percentile-based impact score (45% median upvotes, 30% total stars, 25% paper count with diminishing returns).

**Author & Organization Profiles** -- Tap any author or organization name to view their full publication history, stats, and impact.

**Smart Search** -- Multi-word search across titles, abstracts, keywords, and authors. Results ranked by relevance with sort controls for upvotes, stars, or recency.

**Paper Detail & PDF** -- Full abstract, keywords, author list, and direct links to arXiv, GitHub, and Hugging Face. Read PDFs inline or share them directly.

**Bookmarks** -- Save papers locally for quick access. Swipe or long-press to manage your collection.

**Beautiful Onboarding** -- A polished two-page introduction for first-time users, with optional Hugging Face API token setup.

**Dark & Light Mode** -- Fully adaptive UI with system, light, and dark theme options.

## Getting Started

### Prerequisites

- **Xcode 16** or later
- **iOS 17.0+** deployment target
- A Mac running macOS 14 (Sonoma) or later

### Clone and Run

```bash
git clone https://github.com/WHATDOESTHEFOXSAY2U/TrendingPapers.git
cd TrendingPapers
open TrendingPapers.xcodeproj
```

Select your target device or simulator in Xcode and press **Cmd+R** to build and run.

### Hugging Face API Token (Optional)

The app works without an API token, but you'll hit rate limits faster when browsing large datasets (monthly/annual views). To get a free token:

1. Create an account at [huggingface.co](https://huggingface.co)
2. Go to [Settings > Access Tokens](https://huggingface.co/settings/tokens)
3. Create a new token (read access is sufficient)
4. Enter it in the app during onboarding, or later in **Settings > Hugging Face API Token**

## Architecture

The app follows **MVVM** with SwiftUI and async/await concurrency.

```
TrendingPapers/
├── TrendingPapersApp.swift          # App entry point, tab bar, settings
├── Models/
│   ├── Paper.swift                  # Paper model, TimeFilter, SortOption
│   ├── Organization.swift           # Org aggregation & impact scoring
│   └── Theme.swift                  # Colors, gradients, shared constants
├── ViewModels/
│   ├── PapersViewModel.swift        # Feed state, search, bookmarks, caching
│   └── LeaderboardViewModel.swift   # Org leaderboard state
├── Views/
│   ├── OnboardingView.swift         # First-launch experience
│   ├── FeedView.swift               # Main trending feed
│   ├── LeaderboardView.swift        # Organization rankings
│   ├── PaperDetailView.swift        # Full paper view with PDF
│   ├── SearchView.swift             # Smart search with relevance ranking
│   ├── AuthorProfileView.swift      # Author publication history
│   ├── OrganizationProfileView.swift# Org detail with time filters
│   ├── BookmarksView.swift          # Saved papers
│   ├── PDFViewerView.swift          # Inline PDF reader
│   └── Components/                  # Reusable UI components
└── Services/
    ├── HuggingFaceService.swift     # API client with retry & caching
    └── AppLogger.swift              # Structured logging
```

## Tech Stack

| Component | Technology |
|-----------|-----------|
| UI | SwiftUI |
| Concurrency | Swift async/await, TaskGroup |
| PDF | PDFKit |
| Data source | [Hugging Face Daily Papers API](https://huggingface.co/api/daily_papers) |
| Caching | UserDefaults |
| Minimum target | iOS 17.0 |

## Data Source

All paper metadata is fetched from the [Hugging Face Daily Papers](https://huggingface.co/papers) public API. Paper PDFs are sourced from [arXiv](https://arxiv.org). GitHub star counts come from linked repositories. No data is collected from users.

## License

This project is available under the [MIT License](LICENSE).

---

<p align="center">
  Built with SwiftUI
</p>
