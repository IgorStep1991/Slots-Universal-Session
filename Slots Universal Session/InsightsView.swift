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
    let id: String
    let label: String
    let order: Int
    let value: Double
}

private struct TimeOfDayMetric: Identifiable {
    let period: TimeOfDayPeriod
    let duration: TimeInterval
    let percentage: Double

    var id: TimeOfDayPeriod { period }
}

private enum InsightsPeriod: Int, CaseIterable {
    case week
    case month
    case year

    var title: String {
        switch self {
        case .week: "Week"
        case .month: "Month"
        case .year: "Year"
        }
    }

    var dayCount: Int {
        switch self {
        case .week: 7
        case .month: 30
        case .year: 365
        }
    }
}

private enum TimeOfDayPeriod: String, CaseIterable {
    case morning = "Morning"
    case day = "Day"
    case evening = "Evening"
    case night = "Night"

    var color: Color {
        switch self {
        case .morning: Color(red: 1, green: 0.41, blue: 0.22)
        case .day: Color(red: 0.95, green: 0.8, blue: 0)
        case .evening: AppTheme.red
        case .night: AppTheme.purple
        }
    }

    var legend: String {
        switch self {
        case .morning: "Morning"
        case .day: "Day"
        case .evening: "Evening"
        case .night: "Night"
        }
    }

    static func from(_ date: Date) -> TimeOfDayPeriod {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 6..<12: return .morning
        case 12..<18: return .day
        case 18..<24: return .evening
        default: return .night
        }
    }
}

struct InsightsView: View {
    @Environment(AppStore.self) private var store
    @State private var period = InsightsPeriod.week.rawValue

    private var selectedPeriod: InsightsPeriod {
        InsightsPeriod(rawValue: period) ?? .week
    }

    private var filteredSessions: [GamingSession] {
        let threshold = Calendar.current.date(
            byAdding: .day,
            value: -selectedPeriod.dayCount,
            to: Date()
        ) ?? .distantPast
        return store.sessions.filter { $0.startedAt >= threshold }
    }

    private var sortedSessions: [GamingSession] {
        filteredSessions.sorted { $0.startedAt > $1.startedAt }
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

    private var totalProfit: Double {
        filteredSessions.reduce(0) { $0 + $1.profit }
    }

    private var overallROI: Double {
        let bankroll = filteredSessions.reduce(0) { $0 + $1.startingBankroll }
        return bankroll > 0 ? totalProfit / bankroll * 100 : 0
    }

    private var averageMinutes: Int {
        guard !filteredSessions.isEmpty else { return 0 }
        return Int(filteredSessions.reduce(0) { $0 + $1.duration } / Double(filteredSessions.count) / 60)
    }

    private var stopLossPercent: Int {
        percentOfSessions { $0.endReason == .stopLoss }
    }

    private var takeProfitPercent: Int {
        percentOfSessions { $0.endReason == .takeProfit }
    }

    private var tiltEvents: Int {
        filteredSessions.filter(\.limitAcknowledged).count
    }

    private var winStreak: Int {
        streak { $0.profit > 0 }
    }

    private var lossStreak: Int {
        streak { $0.profit < 0 }
    }

    private var timeOfDayMetrics: [TimeOfDayMetric] {
        let durations = Dictionary(grouping: filteredSessions) { session in
            TimeOfDayPeriod.from(session.startedAt)
        }
        .mapValues { sessions in
            sessions.reduce(0) { $0 + $1.duration }
        }
        let total = max(durations.values.reduce(0, +), 1)

        return TimeOfDayPeriod.allCases.map { period in
            let duration = durations[period] ?? 0
            return TimeOfDayMetric(
                period: period,
                duration: duration,
                percentage: duration / total * 100
            )
        }
    }

    private var bankrollPoints: [BankrollPoint] {
        switch selectedPeriod {
        case .week:
            return weekdayBankrollPoints()
        case .month:
            return dailyBankrollPoints()
        case .year:
            return monthlyBankrollPoints()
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
                        header
                        periodPicker
                        keyPerformanceGrid

                        ROICategoryChartCard(metrics: categoryMetrics, chartNumber: 1)
                        TimeDistributionChartCard(metrics: categoryMetrics, chartNumber: 2)
                        PlayingTimeChartCard(metrics: timeOfDayMetrics, chartNumber: 3)
                        BankrollTrendChartCard(points: bankrollPoints, period: selectedPeriod, chartNumber: 4)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 28)
                    .padding(.bottom, 32)
                    .padding(.top, store.activeSession == nil ? 0 : 44)
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("UNIVERSAL INSIGHTS")
                .font(.caption.weight(.medium))
                .tracking(3)
                .foregroundStyle(AppTheme.secondaryText)
            Text("Performance Analytics")
                .font(.title2.bold())
                .foregroundStyle(.white)
            Text("Weekly · Monthly · Yearly")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
        }
    }

    private var periodPicker: some View {
        HStack(spacing: 0) {
            ForEach(InsightsPeriod.allCases, id: \.rawValue) { item in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        period = item.rawValue
                    }
                } label: {
                    Text(item.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(selectedPeriod == item ? .white : AppTheme.secondaryText)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background {
                            if selectedPeriod == item {
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(AppTheme.red)
                                    .shadow(color: AppTheme.red.opacity(0.45), radius: 12)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(AppTheme.surface.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var keyPerformanceGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("KEY PERFORMANCE")
                .font(.caption.weight(.medium))
                .tracking(3)
                .foregroundStyle(AppTheme.secondaryText)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8)
                ],
                spacing: 8
            ) {
                insightMetric("\(filteredSessions.count)", "Total Sessions")
                insightMetric("\(averageMinutes)m", "Avg Session Time")
                insightMetric(percent(overallROI), "ROI", valueColor: overallROI >= 0 ? AppTheme.green : AppTheme.red)
                insightMetric(totalProfit.signedCurrencyText, "Net Result", valueColor: totalProfit >= 0 ? AppTheme.green : AppTheme.red)
                insightMetric("\(stopLossPercent)%", "Stop Loss %")
                insightMetric("\(takeProfitPercent)%", "Take Profit %")
                insightMetric("\(tiltEvents)", "Tilt Events")
                insightMetric("\(winStreak)", "Win Streak")
                insightMetric("\(lossStreak)", "Loss Streak")
            }
        }
    }

    private func insightMetric(
        _ value: String,
        _ title: String,
        valueColor: Color = .white
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(value)
                .font(.callout.monospaced().weight(.semibold))
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 60)
        .padding(.horizontal, 10)
        .background(AppTheme.surface.opacity(0.95))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(.white.opacity(0.08))
        }
    }

    private func percent(_ value: Double) -> String {
        let prefix = value > 0 ? "+" : ""
        return prefix + value.formatted(.number.precision(.fractionLength(1))) + "%"
    }

    private func percentOfSessions(_ matches: (GamingSession) -> Bool) -> Int {
        guard !filteredSessions.isEmpty else { return 0 }
        let count = filteredSessions.filter(matches).count
        return Int((Double(count) / Double(filteredSessions.count) * 100).rounded())
    }

    private func streak(_ matches: (GamingSession) -> Bool) -> Int {
        var count = 0
        for session in sortedSessions {
            guard matches(session) else { break }
            count += 1
        }
        return count
    }

    private func weekdayBankrollPoints() -> [BankrollPoint] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let days = (0..<7).compactMap { offset in
            calendar.date(byAdding: .day, value: offset - 6, to: today)
        }

        return days.enumerated().map { index, day in
            let nextDay = calendar.date(byAdding: .day, value: 1, to: day) ?? day
            let value = filteredSessions
                .filter { $0.startedAt >= day && $0.startedAt < nextDay }
                .sorted { $0.startedAt < $1.startedAt }
                .last?
                .currentBalance ?? 0
            return BankrollPoint(
                id: "week-\(index)",
                label: day.formatted(.dateTime.weekday(.abbreviated)),
                order: index,
                value: value
            )
        }
    }

    private func dailyBankrollPoints() -> [BankrollPoint] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let days = (0..<30).compactMap { offset in
            calendar.date(byAdding: .day, value: offset - 29, to: today)
        }

        return days.enumerated().compactMap { index, day in
            let nextDay = calendar.date(byAdding: .day, value: 1, to: day) ?? day
            guard let session = filteredSessions
                .filter({ $0.startedAt >= day && $0.startedAt < nextDay })
                .sorted(by: { $0.startedAt < $1.startedAt })
                .last
            else { return nil }

            return BankrollPoint(
                id: "month-\(index)",
                label: day.formatted(.dateTime.day()),
                order: index,
                value: session.currentBalance
            )
        }
    }

    private func monthlyBankrollPoints() -> [BankrollPoint] {
        let calendar = Calendar.current
        let currentMonth = calendar.dateInterval(of: .month, for: Date())?.start ?? Date()
        let months = (0..<12).compactMap { offset in
            calendar.date(byAdding: .month, value: offset - 11, to: currentMonth)
        }

        return months.enumerated().map { index, month in
            let nextMonth = calendar.date(byAdding: .month, value: 1, to: month) ?? month
            let value = filteredSessions
                .filter { $0.startedAt >= month && $0.startedAt < nextMonth }
                .sorted { $0.startedAt < $1.startedAt }
                .last?
                .currentBalance ?? 0
            return BankrollPoint(
                id: "year-\(index)",
                label: month.formatted(.dateTime.month(.abbreviated)),
                order: index,
                value: value
            )
        }
    }
}

private struct AnalyticsChartCard<Content: View>: View {
    let number: Int
    let title: String
    let content: Content

    init(
        number: Int,
        title: String,
        @ViewBuilder content: () -> Content
    ) {
        self.number = number
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("CHART \(number)")
                .font(.caption2.weight(.medium))
                .tracking(3)
                .foregroundStyle(AppTheme.secondaryText)
            Text(title)
                .font(.headline.weight(.semibold))
                .foregroundStyle(.white)
            content
        }
        .padding(16)
        .background(AppTheme.surface.opacity(0.96))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(.white.opacity(0.08))
        }
    }
}

private struct ROICategoryChartCard: View {
    let metrics: [CategoryMetric]
    let chartNumber: Int

    private var scale: ChartScale {
        ChartScale.roi(values: metrics.map(\.roi))
    }

    var body: some View {
        AnalyticsChartCard(number: chartNumber, title: "ROI by Category") {
            Chart(metrics) { item in
                BarMark(
                    x: .value("Category", item.category.title),
                    y: .value("ROI", item.roi),
                    width: .ratio(0.45)
                )
                .foregroundStyle(categoryAnalyticsColor(item.category, isNegative: item.roi < 0))
                .cornerRadius(7)
            }
            .chartYScale(domain: scale.lower...scale.upper)
            .chartYAxis {
                AxisMarks(position: .leading, values: scale.marks) { value in
                    AxisGridLine().foregroundStyle(.clear)
                    AxisTick().foregroundStyle(.white.opacity(0.22))
                    AxisValueLabel {
                        if let number = value.as(Double.self) {
                            Text(number.formatted(.number.precision(.fractionLength(0))) + "%")
                        }
                    }
                    .foregroundStyle(AppTheme.secondaryText)
                    .font(.caption2)
                }
            }
            .chartXAxis {
                AxisMarks(values: GameCategory.allCases.map(\.title)) {
                    AxisGridLine().foregroundStyle(.clear)
                    AxisTick().foregroundStyle(.clear)
                    AxisValueLabel()
                        .foregroundStyle(AppTheme.secondaryText)
                        .font(.caption2)
                }
            }
            .chartPlotStyle { $0.background(.clear) }
            .frame(height: 180)
        }
    }
}

private struct TimeDistributionChartCard: View {
    let metrics: [CategoryMetric]
    let chartNumber: Int

    private var totalDuration: TimeInterval {
        metrics.reduce(0) { $0 + $1.duration }
    }

    var body: some View {
        AnalyticsChartCard(number: chartNumber, title: "Time Distribution") {
            if totalDuration > 0 {
                HStack(spacing: 18) {
                    Chart(metrics) { item in
                        SectorMark(
                            angle: .value("Duration", item.duration),
                            innerRadius: .ratio(0.56),
                            angularInset: 2
                        )
                        .foregroundStyle(categoryAnalyticsColor(item.category))
                    }
                    .chartLegend(.hidden)
                    .frame(width: 158, height: 158)

                    VStack(spacing: 13) {
                        ForEach(metrics) { item in
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 7) {
                                    Circle()
                                        .fill(categoryAnalyticsColor(item.category))
                                        .frame(width: 8, height: 8)
                                    Text(item.category.title)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.white)
                                }
                                Text(percentage(for: item.duration))
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.secondaryText)
                                    .padding(.leading, 15)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .frame(height: 184)
            } else {
                chartEmptyState("No tracked session time for this period.")
            }
        }
    }

    private func percentage(for duration: TimeInterval) -> String {
        "\(Int((duration / totalDuration * 100).rounded()))%"
    }
}

private struct PlayingTimeChartCard: View {
    let metrics: [TimeOfDayMetric]
    let chartNumber: Int

    var body: some View {
        AnalyticsChartCard(number: chartNumber, title: "Playing Time by Period") {
            HStack(spacing: 6) {
                Text("🌅 Morning · ☀️ Day · 🌇 Evening · 🌙 Night")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }

            Chart(metrics) { item in
                BarMark(
                    x: .value("Period", item.period.rawValue),
                    y: .value("Time", item.percentage),
                    width: .ratio(0.44)
                )
                .foregroundStyle(item.period.color)
                .cornerRadius(7)
            }
            .chartYScale(domain: 0...max(60, roundedPercentUpper(metrics.map(\.percentage))))
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 5)) { value in
                    AxisGridLine().foregroundStyle(.clear)
                    AxisTick().foregroundStyle(.clear)
                    AxisValueLabel {
                        if let number = value.as(Double.self) {
                            Text(number.formatted(.number.precision(.fractionLength(0))) + "%")
                        }
                    }
                    .foregroundStyle(AppTheme.secondaryText)
                    .font(.caption2)
                }
            }
            .chartXAxis {
                AxisMarks(values: TimeOfDayPeriod.allCases.map(\.rawValue)) {
                    AxisGridLine().foregroundStyle(.clear)
                    AxisTick().foregroundStyle(.clear)
                    AxisValueLabel()
                        .foregroundStyle(AppTheme.secondaryText)
                        .font(.caption2)
                }
            }
            .chartPlotStyle { $0.background(.clear) }
            .frame(height: 168)
        }
    }
}

private struct BankrollTrendChartCard: View {
    let points: [BankrollPoint]
    let period: InsightsPeriod
    let chartNumber: Int

    private var scale: ChartScale {
        ChartScale.bankroll(values: points.map(\.value))
    }

    var body: some View {
        AnalyticsChartCard(number: chartNumber, title: "Bankroll Trend") {
            if points.contains(where: { $0.value > 0 }) {
                Chart(points) { point in
                    AreaMark(
                        x: .value("Period", point.label),
                        y: .value("Balance", point.value)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppTheme.green.opacity(0.32), AppTheme.green.opacity(0.03)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Period", point.label),
                        y: .value("Balance", point.value)
                    )
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(AppTheme.green)

                    PointMark(
                        x: .value("Period", point.label),
                        y: .value("Balance", point.value)
                    )
                    .symbolSize(45)
                    .foregroundStyle(AppTheme.green)
                }
                .chartYScale(domain: scale.lower...scale.upper)
                .chartYAxis {
                    AxisMarks(position: .leading, values: scale.marks) { value in
                        AxisGridLine().foregroundStyle(.clear)
                        AxisTick().foregroundStyle(.clear)
                        AxisValueLabel {
                            if let number = value.as(Double.self) {
                                Text(moneyAxis(number))
                            }
                        }
                        .foregroundStyle(AppTheme.secondaryText)
                        .font(.caption2)
                    }
                }
                .chartXAxis {
                    AxisMarks(values: points.map(\.label)) {
                        AxisGridLine().foregroundStyle(.clear)
                        AxisTick().foregroundStyle(.clear)
                        AxisValueLabel()
                            .foregroundStyle(AppTheme.secondaryText)
                            .font(.caption2)
                    }
                }
                .chartPlotStyle { $0.background(.clear) }
                .frame(height: 180)
            } else {
                chartEmptyState("No bankroll movement for this period.")
            }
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
        var lower = floor(minimum / 10) * 10
        var upper = ceil(maximum / 10) * 10

        if lower == upper {
            lower = min(lower, -10)
            upper = max(upper, 30)
        }

        return ChartScale(
            lower: min(lower, -10),
            upper: max(upper, 30),
            marks: strideValues(from: min(lower, -10), through: max(upper, 30), by: 10)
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
        case ...1: multiplier = 1
        case ...2: multiplier = 2
        case ...3: multiplier = 3
        case ...5: multiplier = 5
        default: multiplier = 10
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

private func categoryAnalyticsColor(_ category: GameCategory, isNegative: Bool = false) -> Color {
    if isNegative { return category == .wheel ? AppTheme.purple : AppTheme.red }

    switch category {
    case .slots: return AppTheme.red
    case .wheel: return AppTheme.purple
    case .crash: return Color(red: 1, green: 0.41, blue: 0.22)
    case .plinko: return AppTheme.pink
    case .cards: return AppTheme.green
    }
}

private func roundedPercentUpper(_ values: [Double]) -> Double {
    let maximum = max(values.max() ?? 0, 0)
    return max(15, ceil(maximum / 15) * 15)
}

private func moneyAxis(_ value: Double) -> String {
    if value >= 1000 {
        return "$" + (value / 1000).formatted(.number.precision(.fractionLength(1))) + "k"
    }
    return value.currencyText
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
    .frame(height: 150)
}
