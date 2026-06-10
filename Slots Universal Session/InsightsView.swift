import Charts
import SwiftUI

struct CategoryMetric: Identifiable {
    let category: GameCategory
    let profit: Double
    let bankroll: Double
    let duration: TimeInterval

    var id: GameCategory { category }
    var roi: Double { bankroll > 0 ? profit / bankroll * 100 : 0 }
}

struct BankrollPoint: Identifiable {
    let id: UUID
    let date: Date
    let value: Double
}

private enum InsightsPeriod: Int {
    case week
    case month
}

struct InsightsView: View {
    @Environment(AppStore.self) private var store
    @State private var period = InsightsPeriod.week.rawValue
    @State private var bankrollCategory: GameCategory?

    private var selectedPeriod: InsightsPeriod {
        InsightsPeriod(rawValue: period) ?? .week
    }

    private var filteredSessions: [GamingSession] {
        let days = selectedPeriod == .week ? 7 : 30
        let threshold = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? .distantPast
        return store.sessions.filter { $0.startedAt >= threshold }
    }

    private var categoryMetrics: [CategoryMetric] {
        GameCategory.allCases.map { category in
            let sessions = filteredSessions.filter { $0.category == category }
            return CategoryMetric(
                category: category,
                profit: sessions.reduce(0) { $0 + $1.profit },
                bankroll: sessions.reduce(0) { $0 + $1.startingBankroll },
                duration: sessions.reduce(0) { $0 + $1.duration }
            )
        }
    }

    private var overallROI: Double {
        let bankroll = filteredSessions.reduce(0) { $0 + $1.startingBankroll }
        let profit = filteredSessions.reduce(0) { $0 + $1.profit }
        return bankroll > 0 ? profit / bankroll * 100 : 0
    }

    private var averageMinutes: Int {
        guard !filteredSessions.isEmpty else { return 0 }
        return Int(filteredSessions.reduce(0) { $0 + $1.duration } / Double(filteredSessions.count) / 60)
    }

    private var compliance: Double {
        guard !filteredSessions.isEmpty else { return 0 }
        let compliant = filteredSessions.filter(\.compliedWithLimits).count
        return Double(compliant) / Double(filteredSessions.count) * 100
    }

    private var bankrollPoints: [BankrollPoint] {
        filteredSessions
            .filter { bankrollCategory == nil || $0.category == bankrollCategory }
            .sorted { $0.startedAt < $1.startedAt }
            .map {
                BankrollPoint(
                    id: $0.id,
                    date: $0.startedAt,
                    value: $0.currentBalance
                )
            }
    }

    var body: some View {
        ZStack {
            AppBackground()
            if store.sessions.isEmpty {
                ContentUnavailableView {
                    Label("No Analytics Yet", systemImage: "chart.xyaxis.line")
                } description: {
                    Text("Complete your first session to unlock performance insights.")
                } actions: {
                    Button("Start Tracking") { store.selectedTab = .library }
                        .buttonStyle(EmptyStateButtonStyle())
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Picker("Period", selection: $period) {
                            Text("Week").tag(InsightsPeriod.week.rawValue)
                            Text("Month").tag(InsightsPeriod.month.rawValue)
                        }
                        .pickerStyle(.segmented)

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())]) {
                            insightMetric("Total Sessions", "\(filteredSessions.count)", "person.2", AppTheme.cyan)
                            insightMetric("Overall ROI", percent(overallROI), "arrow.up.right", overallROI >= 0 ? AppTheme.green : AppTheme.red)
                            insightMetric("Avg Session", "\(averageMinutes) min", "clock", AppTheme.purple)
                            insightMetric("Compliance", "\(Int(compliance))%", "checkmark.shield", .white)
                        }

                        ROICategoryChartCard(metrics: categoryMetrics)
                        TimeDistributionChartCard(metrics: categoryMetrics)
                        BankrollTrendChartCard(
                            points: bankrollPoints,
                            period: selectedPeriod,
                            selectedCategory: $bankrollCategory
                        )
                    }
                    .padding()
                    .padding(.top, store.activeSession == nil ? 0 : 44)
                }
            }
        }
        .navigationTitle("Universal Insights")
    }

    private func insightMetric(_ title: String, _ value: String, _ icon: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
            Text(value)
                .font(.title2.monospaced())
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private func percent(_ value: Double) -> String {
        let prefix = value > 0 ? "+" : ""
        return prefix + value.formatted(.number.precision(.fractionLength(1))) + "%"
    }
}

private struct AnalyticsChartCard<Content: View>: View {
    let title: String
    var trailing: AnyView?
    let content: Content

    init(
        title: String,
        trailing: AnyView? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.trailing = trailing
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Spacer()
                trailing
            }
            content
        }
        .padding(20)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.surface.opacity(0.82))
                .overlay {
                    LinearGradient(
                        colors: [
                            Color(red: 0.45, green: 0.34, blue: 0.98).opacity(0.27),
                            Color(red: 0.75, green: 0.39, blue: 0.95).opacity(0.22),
                            Color(red: 0.32, green: 0.82, blue: 0.91).opacity(0.24)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .overlay {
                    LinearGradient(
                        colors: [.white.opacity(0.07), .clear],
                        startPoint: .top,
                        endPoint: .center
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.white.opacity(0.18), lineWidth: 0.8)
        }
        .shadow(color: AppTheme.purple.opacity(0.24), radius: 20, y: 5)
        .shadow(color: AppTheme.cyan.opacity(0.16), radius: 14, y: 8)
        .padding(.vertical, 4)
    }
}

private struct ROICategoryChartCard: View {
    let metrics: [CategoryMetric]

    private var scale: ChartScale {
        ChartScale.roi(values: metrics.map(\.roi))
    }

    var body: some View {
        AnalyticsChartCard(title: "ROI by Category") {
            Chart(metrics) { item in
                BarMark(
                    x: .value("Category", item.category.title),
                    y: .value("ROI", item.roi),
                    width: .ratio(0.72)
                )
                .foregroundStyle(item.roi >= 0 ? AppTheme.green : AppTheme.red)
                .cornerRadius(7)
            }
            .chartYScale(domain: scale.lower...scale.upper)
            .chartYAxis {
                AxisMarks(position: .leading, values: scale.marks) { value in
                    AxisGridLine()
                        .foregroundStyle(.clear)
                    AxisTick()
                        .foregroundStyle(.white.opacity(0.55))
                    AxisValueLabel {
                        if let number = value.as(Double.self) {
                            Text(number.formatted(.number.precision(.fractionLength(0))))
                        }
                    }
                    .foregroundStyle(.white.opacity(0.72))
                    .font(.caption2)
                }
            }
            .chartXAxis {
                AxisMarks(values: GameCategory.allCases.map(\.title)) { value in
                    AxisGridLine()
                        .foregroundStyle(.clear)
                    AxisTick()
                        .foregroundStyle(.white.opacity(0.5))
                    AxisValueLabel()
                        .foregroundStyle(.white.opacity(0.72))
                        .font(.caption2)
                }
            }
            .chartPlotStyle { plot in
                plot
                    .background(.clear)
            }
            .frame(height: 190)
        }
    }
}

private struct TimeDistributionChartCard: View {
    let metrics: [CategoryMetric]

    private var totalDuration: TimeInterval {
        metrics.reduce(0) { $0 + $1.duration }
    }

    var body: some View {
        AnalyticsChartCard(title: "Time Distribution") {
            if totalDuration > 0 {
                HStack(spacing: 22) {
                    Chart(metrics) { item in
                        SectorMark(
                            angle: .value("Duration", item.duration),
                            innerRadius: .ratio(0.58),
                            angularInset: 1
                        )
                        .foregroundStyle(AppTheme.categoryColor(item.category))
                        .cornerRadius(2)
                    }
                    .chartLegend(.hidden)
                    .frame(width: 150, height: 150)

                    VStack(spacing: 11) {
                        ForEach(metrics) { item in
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(AppTheme.categoryColor(item.category))
                                    .frame(width: 11, height: 11)
                                Text(item.category.title)
                                    .foregroundStyle(.white.opacity(0.72))
                                Spacer(minLength: 8)
                                Text(percentage(for: item.duration))
                                    .font(.caption.monospacedDigit().weight(.semibold))
                                    .foregroundStyle(.white)
                            }
                            .font(.caption)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .frame(height: 170)
            } else {
                chartEmptyState("No tracked session time for this period.")
            }
        }
    }

    private func percentage(for duration: TimeInterval) -> String {
        "\(Int((duration / totalDuration * 100).rounded()))%"
    }
}

private struct BankrollTrendChartCard: View {
    let points: [BankrollPoint]
    let period: InsightsPeriod
    @Binding var selectedCategory: GameCategory?

    private var scale: ChartScale {
        ChartScale.bankroll(values: points.map(\.value))
    }

    var body: some View {
        AnalyticsChartCard(
            title: "Bankroll Trend",
            trailing: AnyView(categoryMenu)
        ) {
            if points.isEmpty {
                chartEmptyState("No sessions match this game filter.")
            } else {
                Chart(points) { point in
                    LineMark(
                        x: .value("Date", point.date),
                        y: .value("Balance", point.value)
                    )
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppTheme.cyan, AppTheme.purple],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )

                    PointMark(
                        x: .value("Date", point.date),
                        y: .value("Balance", point.value)
                    )
                    .symbolSize(70)
                    .foregroundStyle(AppTheme.cyan)
                    .annotation(position: .overlay) {
                        Circle()
                            .stroke(AppTheme.background, lineWidth: 2)
                            .frame(width: 10, height: 10)
                    }
                }
                .chartYScale(domain: scale.lower...scale.upper)
                .chartYAxis {
                    AxisMarks(position: .leading, values: scale.marks) { value in
                        AxisGridLine()
                            .foregroundStyle(.clear)
                        AxisTick()
                            .foregroundStyle(.white.opacity(0.55))
                        AxisValueLabel {
                            if let number = value.as(Double.self) {
                                Text(number.formatted(.number.precision(.fractionLength(0))))
                            }
                        }
                        .foregroundStyle(.white.opacity(0.72))
                        .font(.caption2)
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 5)) { value in
                        AxisGridLine()
                            .foregroundStyle(.clear)
                        AxisTick()
                            .foregroundStyle(.white.opacity(0.5))
                        AxisValueLabel {
                            if let date = value.as(Date.self) {
                                Text(axisLabel(for: date))
                            }
                        }
                        .foregroundStyle(.white.opacity(0.72))
                        .font(.caption2)
                    }
                }
                .chartPlotStyle { plot in
                    plot
                        .background(.clear)
                }
                .frame(height: 190)
            }
        }
    }

    private var categoryMenu: some View {
        Menu {
            Button {
                selectedCategory = nil
            } label: {
                if selectedCategory == nil {
                    Label("All Games", systemImage: "checkmark")
                } else {
                    Text("All Games")
                }
            }

            ForEach(GameCategory.allCases) { category in
                Button {
                    selectedCategory = category
                } label: {
                    if selectedCategory == category {
                        Label(category.title, systemImage: "checkmark")
                    } else {
                        Text(category.title)
                    }
                }
            }
        } label: {
            HStack(spacing: 7) {
                Text(selectedCategory?.title ?? "All Games")
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(.white.opacity(0.9))
            .padding(.horizontal, 13)
            .frame(height: 32)
            .background(.white.opacity(0.16))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(.white.opacity(0.28))
            }
        }
    }

    private func axisLabel(for date: Date) -> String {
        switch period {
        case .week:
            return "W\(Calendar.current.component(.weekOfMonth, from: date))"
        case .month:
            return date.formatted(.dateTime.month(.abbreviated))
        }
    }
}

private struct ChartScale {
    let lower: Double
    let upper: Double
    let marks: [Double]

    static func roi(values: [Double]) -> ChartScale {
        let minimum = min(values.min() ?? 0, 0)
        let maximum = max(values.max() ?? 0, 0)
        var lower = floor(minimum / 5) * 5
        var upper = ceil(maximum / 5) * 5

        if lower == upper {
            lower -= 5
            upper += 5
        }

        return ChartScale(
            lower: lower,
            upper: upper,
            marks: strideValues(from: lower, through: upper, by: 5)
        )
    }

    static func bankroll(values: [Double]) -> ChartScale {
        let maximum = max(values.max() ?? 0, 0)
        let rawStep = maximum > 0 ? maximum / 4 : 100
        let step = niceStep(rawStep)
        let upper = max(ceil(maximum / step) * step, step * 4)

        return ChartScale(
            lower: 0,
            upper: upper,
            marks: strideValues(from: 0, through: upper, by: step)
        )
    }

    private static func niceStep(_ rawValue: Double) -> Double {
        guard rawValue > 0 else { return 100 }
        let magnitude = pow(10, floor(log10(rawValue)))
        let normalized = rawValue / magnitude
        let multiplier: Double

        switch normalized {
        case ...1:
            multiplier = 1
        case ...2:
            multiplier = 2
        case ...3:
            multiplier = 3
        case ...5:
            multiplier = 5
        default:
            multiplier = 10
        }

        return multiplier * magnitude
    }

    private static func strideValues(from start: Double, through end: Double, by step: Double) -> [Double] {
        guard step > 0 else { return [start, end] }
        var values: [Double] = []
        var current = start

        while current <= end + step * 0.001 {
            values.append(current)
            current += step
        }
        return values
    }
}

@ViewBuilder
private func chartEmptyState(_ message: String) -> some View {
    VStack(spacing: 10) {
        Image(systemName: "chart.xyaxis.line")
            .font(.title2)
            .foregroundStyle(.white.opacity(0.8))
        Text(message)
            .font(.caption)
            .foregroundStyle(.white.opacity(0.75))
            .multilineTextAlignment(.center)
    }
    .frame(maxWidth: .infinity)
    .frame(height: 170)
}
