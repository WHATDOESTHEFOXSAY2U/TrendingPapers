import SwiftUI

struct FilterBarView: View {
    @Binding var selectedFilter: TimeFilter
    let onFilterChange: (TimeFilter) -> Void

    var body: some View {
        HStack(spacing: 6) {
            ForEach(TimeFilter.allCases) { filter in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        onFilterChange(filter)
                    }
                } label: {
                    Text(filter.rawValue)
                        .font(.system(size: 13, weight: .semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(selectedFilter == filter ? AppTheme.accent : Color(.quaternarySystemFill))
                        .foregroundStyle(selectedFilter == filter ? .white : AppTheme.secondaryText)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(filter.rawValue)
                .accessibilityHint("Loads papers for this time range")
            }
            Spacer()
        }
    }
}

struct MonthPickerBar: View {
    @Binding var year: Int
    @Binding var month: Int
    let onChange: (Int, Int) -> Void

    private let monthNames = Calendar.current.shortMonthSymbols

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    yearSelector

                    ForEach(1...12, id: \.self) { m in
                        let isFuture = isFutureMonth(m)
                        Button {
                            guard !isFuture else { return }
                            withAnimation(.spring(response: 0.3)) {
                                month = m
                                onChange(year, m)
                            }
                        } label: {
                            Text(monthNames[m - 1])
                                .font(.system(size: 12, weight: month == m ? .bold : .medium))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(month == m ? AppTheme.accent.opacity(0.15) : Color.clear)
                                .foregroundStyle(
                                    isFuture ? AppTheme.tertiaryText :
                                    month == m ? AppTheme.accent : AppTheme.secondaryText
                                )
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(isFuture)
                        .id(m)
                        .accessibilityLabel(monthNames[m - 1])
                        .accessibilityHint("Loads papers from this month")
                    }
                }
            }
            .onAppear {
                proxy.scrollTo(month, anchor: .center)
            }
        }
    }

    private var yearSelector: some View {
        Menu {
            ForEach((2023...Calendar.current.component(.year, from: Date())).reversed(), id: \.self) { y in
                Button("\(String(y))") {
                    year = y
                    let maxMonth = y == Calendar.current.component(.year, from: Date())
                        ? Calendar.current.component(.month, from: Date()) : 12
                    if month > maxMonth { month = maxMonth }
                    onChange(year, month)
                }
            }
        } label: {
            HStack(spacing: 2) {
                Text(String(year))
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .bold))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color(.quaternarySystemFill))
            .foregroundStyle(AppTheme.primaryText)
            .clipShape(Capsule())
        }
        .accessibilityLabel("Select year")
    }

    private func isFutureMonth(_ m: Int) -> Bool {
        let cal = Calendar.current
        let now = Date()
        let currentYear = cal.component(.year, from: now)
        let currentMonth = cal.component(.month, from: now)
        return year > currentYear || (year == currentYear && m > currentMonth)
    }
}

struct YearPickerBar: View {
    let selectedYear: Int
    let onChange: (Int) -> Void

    private var years: [Int] {
        let current = Calendar.current.component(.year, from: Date())
        return Array((2023...current).reversed())
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(years, id: \.self) { year in
                    Button { onChange(year) } label: {
                        Text(String(year))
                            .font(.system(size: 13, weight: selectedYear == year ? .bold : .medium))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(
                                selectedYear == year
                                    ? AppTheme.accent.opacity(0.15)
                                    : Color(.quaternarySystemFill)
                            )
                            .foregroundStyle(
                                selectedYear == year
                                    ? AppTheme.accent
                                    : AppTheme.secondaryText
                            )
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().strokeBorder(
                                    selectedYear == year
                                        ? AppTheme.accent.opacity(0.3)
                                        : Color.clear,
                                    lineWidth: 1
                                )
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct SortToggle: View {
    @Binding var selected: SortOption
    let onChange: (SortOption) -> Void

    var body: some View {
        Menu {
            ForEach(SortOption.allCases) { opt in
                Button {
                    onChange(opt)
                } label: {
                    Label(opt.rawValue, systemImage: opt.icon)
                }
            }
        } label: {
            Image(systemName: "line.3.horizontal.decrease")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(AppTheme.primaryText)
                .frame(width: 32, height: 32)
                .background(Color(.quaternarySystemFill))
                .clipShape(Circle())
        }
        .accessibilityLabel("Sort papers")
        .accessibilityHint("Changes how the list is ordered")
    }
}
