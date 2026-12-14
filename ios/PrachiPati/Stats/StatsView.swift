import Charts
import SwiftUI

/// Chart colours, validated (dataviz validator) on the dark wine surface:
/// grown/withered pass lightness, chroma, colour-blind and contrast checks;
/// the intensity ramp is one hue with monotone lightness.
enum StatsColors {
    static let grown = Color(hex: 0x4BAA76)
    static let withered = Color(hex: 0x9A84E6)
    /// De-emphasis for the "everything else" bars in emphasis charts.
    static let muted = Color.white.opacity(0.22)
    static let grid = Color.white.opacity(0.08)
    static let empty = Color.white.opacity(0.06)
    static let ramp: [Color] = [0x2A5A3D, 0x357A50, 0x4BAA76, 0x78C997, 0xB4E6C4].map { Color(hex: $0) }
}

struct StatsView: View {
    @Environment(GardenModel.self) private var garden
    @State private var period: StatsPeriod = .week

    var body: some View {
        let stats = FocusStats.compute(trees: garden.forest, period: period)

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 10) {
                    Eyebrow(text: "Stats").reveal(0)
                    PageTitle(title: "Focus,", accent: "in depth").reveal(1)
                }
                .padding(.top, 12)
                .padding(.bottom, 22)

                periodPicker
                    .padding(.bottom, 22)
                    .reveal(2)

                if garden.forest.isEmpty {
                    emptyState.reveal(3)
                } else {
                    VStack(spacing: 14) {
                        HeroFigure(stats: stats)
                        KPIGrid(stats: stats)
                        OverTimeCard(stats: stats)
                        TimeOfDayCard(stats: stats)
                        WeekdayCard(stats: stats)
                        LengthsCard(stats: stats)
                        CompletionCard(stats: stats)
                        HeatmapCard(stats: stats)
                        RecordsCard(records: stats.records)
                    }
                    .reveal(3)
                    .id(period) // re-render cleanly when the period changes
                    .transition(.opacity)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
            .animation(Theme.easeOut, value: period)
        }
        .scrollIndicators(.hidden)
        .background(WineBackground())
    }

    /// One filter row; it scopes everything below it except cards marked
    /// "last 12 weeks", "last 18 weeks" or "all time".
    private var periodPicker: some View {
        HStack(spacing: 6) {
            ForEach(StatsPeriod.allCases) { p in
                let on = p == period
                Button {
                    Haptics.tick()
                    period = p
                } label: {
                    Text(p.label)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(on ? Theme.wine1 : Theme.ink2)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(on ? Theme.ink : Color.white.opacity(0.06), in: Capsule())
                        .overlay(Capsule().strokeBorder(on ? Color.clear : Theme.line))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }

    private var emptyState: some View {
        Card {
            VStack(spacing: 14) {
                Image(systemName: "chart.bar.xaxis")
                    .font(.system(size: 24))
                    .foregroundStyle(Theme.rose)
                    .frame(width: 56, height: 56)
                    .background(Theme.rose.opacity(0.12), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                Text("No sessions yet").font(.display(22)).foregroundStyle(Theme.ink)
                Text("Plant a tree in the Garden. Every session shows up here, with when, how long and how often.")
                    .font(.system(size: 15, weight: .light))
                    .foregroundStyle(Theme.ink2)
                    .multilineTextAlignment(.center)
            }
            .padding(.vertical, 48)
            .padding(.horizontal, 28)
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Headline

private struct HeroFigure: View {
    let stats: FocusStats

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                Text("Focus time · \(stats.period.label.lowercased())")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.ink3)
                Text(formatMinutes(stats.totalMinutes))
                    .font(.system(size: 56, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                if let previous = stats.previousMinutes, let comparison = stats.period.comparison {
                    delta(current: stats.totalMinutes, previous: previous, comparison: comparison)
                }
                // Thin split of the time: grown vs withered (figures in the tiles below)
                if stats.totalMinutes > 0 {
                    SplitBar(grown: stats.grownMinutes, withered: stats.witheredMinutes)
                        .padding(.top, 6)
                    HStack(spacing: 16) {
                        LegendKey(color: StatsColors.grown, text: "Grown \(formatMinutes(stats.grownMinutes))")
                        LegendKey(color: StatsColors.withered, text: "Withered \(formatMinutes(stats.witheredMinutes))")
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private func delta(current: Int, previous: Int, comparison: String) -> some View {
        let diff = current - previous
        HStack(spacing: 6) {
            Image(systemName: diff > 0 ? "arrow.up.right" : diff < 0 ? "arrow.down.right" : "equal")
                .font(.system(size: 12, weight: .semibold))
            if diff == 0 {
                Text("Same as the \(comparison)")
            } else {
                Text("\(formatMinutes(abs(diff))) \(diff > 0 ? "more" : "less") than the \(comparison)")
            }
        }
        .font(.system(size: 14))
        .foregroundStyle(Theme.ink2)
    }
}

private struct SplitBar: View {
    let grown: Int
    let withered: Int

    var body: some View {
        GeometryReader { geo in
            let total = max(1, grown + withered)
            let gap: CGFloat = grown > 0 && withered > 0 ? 2 : 0
            let w = geo.size.width - gap
            HStack(spacing: gap) {
                if grown > 0 { Capsule().fill(StatsColors.grown).frame(width: w * CGFloat(grown) / CGFloat(total)) }
                if withered > 0 { Capsule().fill(StatsColors.withered).frame(width: w * CGFloat(withered) / CGFloat(total)) }
            }
        }
        .frame(height: 8)
        .accessibilityElement()
        .accessibilityLabel("Grown \(formatMinutes(grown)), withered \(formatMinutes(withered))")
    }
}

private struct LegendKey: View {
    let color: Color
    let text: String

    var body: some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 10, height: 10)
            Text(text).font(.system(size: 12)).foregroundStyle(Theme.ink2)
        }
    }
}

// MARK: - Stat tiles

private struct KPIGrid: View {
    let stats: FocusStats

    var body: some View {
        let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
        LazyVGrid(columns: columns, spacing: 10) {
            StatTile(label: "Trees grown", value: "\(stats.grown)", note: "\(stats.sessions) sessions")
            StatTile(label: "Completion rate",
                     value: stats.completionRate.map { "\(Int(($0 * 100).rounded()))%" } ?? "—",
                     note: "\(stats.withered) withered")
            StatTile(label: "Average session", value: stats.averageSession.map(formatMinutes) ?? "—", note: "grown trees")
            StatTile(label: "Longest session", value: stats.longestSession.map(formatMinutes) ?? "—", note: "in this period")
            StatTile(label: "Focus days", value: "\(stats.focusDays)", note: "of \(stats.daysInPeriod) days")
            StatTile(label: "Per focus day", value: stats.averagePerFocusDay.map(formatMinutes) ?? "—", note: "on average")
            StatTile(label: "Current streak", value: "\(stats.currentStreak) day\(stats.currentStreak == 1 ? "" : "s")",
                     note: "days in a row with a tree", icon: "flame")
            StatTile(label: "Best streak", value: "\(stats.bestStreak) day\(stats.bestStreak == 1 ? "" : "s")",
                     note: "all time", icon: "trophy")
            StatTile(label: "Gave up after", value: stats.averageGiveUp.map(formatMinutes) ?? "—",
                     note: "average, withered trees")
            StatTile(label: "Sessions per day", value: stats.daysInPeriod == 0 ? "—"
                        : String(format: "%.1f", Double(stats.sessions) / Double(stats.daysInPeriod)),
                     note: "including rest days")
        }
    }
}

private struct StatTile: View {
    let label: String
    let value: String
    var note: String? = nil
    var icon: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                if let icon { Image(systemName: icon).font(.system(size: 11)) }
                Text(label)
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Theme.ink3)
            Text(value)
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if let note {
                Text(note).font(.system(size: 12)).foregroundStyle(Theme.ink3).lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.glass, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.line))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Chart card shell (with a table view for every chart)

struct DataRow: Identifiable {
    let label: String
    let value: String
    var id: String { label }
}

private struct ChartCard<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    var caption: String? = nil
    let rows: [DataRow]
    @ViewBuilder var content: Content
    @State private var showData = false

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title).font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.ink)
                        if let subtitle {
                            Text(subtitle).font(.system(size: 12)).foregroundStyle(Theme.ink3)
                        }
                    }
                    Spacer()
                    Button(showData ? "Chart" : "Data") {
                        withAnimation(Theme.easeOut) { showData.toggle() }
                    }
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.ink2)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.06), in: Capsule())
                    .accessibilityLabel(showData ? "Show chart" : "Show data table")
                }

                if showData {
                    VStack(spacing: 0) {
                        ForEach(rows) { row in
                            HStack {
                                Text(row.label).foregroundStyle(Theme.ink2)
                                Spacer()
                                Text(row.value).monospacedDigit().foregroundStyle(Theme.ink)
                            }
                            .font(.system(size: 14))
                            .padding(.vertical, 7)
                            if row.id != rows.last?.id {
                                Rectangle().fill(Theme.line).frame(height: 1)
                            }
                        }
                        if rows.isEmpty {
                            Text("No data in this period.").font(.system(size: 14)).foregroundStyle(Theme.ink3)
                        }
                    }
                    .transition(.opacity)
                } else {
                    content.transition(.opacity)
                }

                if let caption {
                    Text(caption).font(.system(size: 13)).foregroundStyle(Theme.ink2)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Small floating readout for a selected mark. Identity comes from the swatch;
/// text stays in the text inks.
private struct ChartTooltip: View {
    let title: String
    let lines: [(color: Color?, text: String)]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.ink)
            ForEach(lines.indices, id: \.self) { i in
                HStack(spacing: 6) {
                    if let c = lines[i].color { RoundedRectangle(cornerRadius: 2).fill(c).frame(width: 8, height: 8) }
                    Text(lines[i].text).font(.system(size: 12)).foregroundStyle(Theme.ink2)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color(hex: 0x2A1119).opacity(0.96), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Theme.line))
    }
}

/// Shared axis styling: hairline solid grid, recessive labels.
private struct MinutesAxis: AxisContent {
    var body: some AxisContent {
        AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
            AxisGridLine(stroke: StrokeStyle(lineWidth: 1)).foregroundStyle(StatsColors.grid)
            AxisValueLabel {
                if let v = value.as(Double.self) { Text(formatMinutes(Int(v))) }
            }
            .foregroundStyle(Theme.ink3)
        }
    }
}

// MARK: - Focus over time

private struct OverTimeCard: View {
    let stats: FocusStats
    @State private var selected: String?

    private var labels: [String: String] {
        Dictionary(uniqueKeysWithValues: stats.buckets.map { ($0.key, $0.label) })
    }

    private var ticks: [String] {
        let keys = stats.buckets.map(\.key)
        let every: Int
        switch stats.period {
        case .week, .year: every = 1
        case .month: every = 5
        case .all: every = max(1, Int(ceil(Double(keys.count) / 6)))
        }
        return keys.enumerated().compactMap { i, k in
            (keys.count - 1 - i) % every == 0 ? k : nil // always label the latest
        }
    }

    private var barWidth: MarkDimension {
        let n = max(stats.buckets.count, 1)
        return .fixed(min(22, max(4, 300 / CGFloat(n) * 0.6)))
    }

    var body: some View {
        let avg = stats.averageBucketMinutes
        let unit = stats.period == .week || stats.period == .month ? "day" : "month"

        ChartCard(
            title: "Focus over time",
            subtitle: "Minutes per \(unit) · tap a bar for details",
            rows: stats.buckets.reversed().map {
                DataRow(label: $0.longLabel,
                        value: "\(formatMinutes($0.grownMinutes)) grown · \(formatMinutes($0.witheredMinutes)) withered")
            }
        ) {
            Chart {
                ForEach(stats.buckets) { b in
                    BarMark(x: .value("Period", b.key), y: .value("Minutes", Double(b.grownMinutes)), width: barWidth)
                        .foregroundStyle(by: .value("Result", "Grown"))
                        .cornerRadius(3)
                    BarMark(x: .value("Period", b.key), y: .value("Minutes", Double(b.witheredMinutes)), width: barWidth)
                        .foregroundStyle(by: .value("Result", "Withered"))
                        .cornerRadius(3)
                }
                if avg > 0 {
                    RuleMark(y: .value("Average", avg))
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                        .foregroundStyle(Theme.ink2)
                        .annotation(position: .top, alignment: .leading, spacing: 2) {
                            Text("avg \(formatMinutes(Int(avg.rounded())))")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Theme.ink2)
                        }
                }
                if let selected, let b = stats.buckets.first(where: { $0.key == selected }) {
                    RuleMark(x: .value("Period", selected))
                        .foregroundStyle(Color.white.opacity(0.18))
                        .lineStyle(StrokeStyle(lineWidth: 1))
                        .annotation(position: .top, spacing: 4,
                                    overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                            ChartTooltip(title: b.longLabel, lines: [
                                (StatsColors.grown, "\(formatMinutes(b.grownMinutes)) grown · \(b.grown) tree\(b.grown == 1 ? "" : "s")"),
                                (StatsColors.withered, "\(formatMinutes(b.witheredMinutes)) withered · \(b.withered)"),
                            ])
                        }
                }
            }
            .chartForegroundStyleScale(["Grown": StatsColors.grown, "Withered": StatsColors.withered])
            .chartLegend(position: .top, alignment: .leading, spacing: 10)
            .chartXSelection(value: $selected)
            .chartXAxis {
                AxisMarks(values: ticks) { value in
                    AxisValueLabel {
                        if let key = value.as(String.self) { Text(labels[key] ?? "") }
                    }
                    .foregroundStyle(Theme.ink3)
                }
            }
            .chartYAxis { MinutesAxis() }
            .frame(height: 220)
        }
    }
}

// MARK: - Time of day

private struct TimeOfDayCard: View {
    let stats: FocusStats
    @State private var selected: Double?

    static func hourLabel(_ h: Int) -> String {
        switch h {
        case 0, 24: "12a"
        case 12: "12p"
        default: h < 12 ? "\(h)a" : "\(h - 12)p"
        }
    }

    static func hourName(_ h: Int) -> String {
        switch h {
        case 0: "midnight"
        case 12: "noon"
        default: h < 12 ? "\(h) AM" : "\(h - 12) PM"
        }
    }

    var body: some View {
        let peak = stats.peakHour?.hour

        ChartCard(
            title: "Time of day",
            subtitle: "When the focus happens (New York time)",
            caption: stats.peakHour.map { "Most focused around \(Self.hourName($0.hour))." },
            rows: stats.byHour.filter { $0.minutes > 0 }.map {
                DataRow(label: "\(Self.hourName($0.hour)) – \(Self.hourName(($0.hour + 1) % 24))",
                        value: formatMinutes(Int($0.minutes)))
            }
        ) {
            Chart {
                ForEach(stats.byHour) { h in
                    BarMark(x: .value("Hour", Double(h.hour)), y: .value("Minutes", h.minutes), width: .fixed(8))
                        .foregroundStyle(h.hour == peak ? StatsColors.grown : StatsColors.muted)
                        .cornerRadius(2)
                }
                if let selected, let h = stats.byHour.first(where: { $0.hour == Int(selected.rounded()) }) {
                    RuleMark(x: .value("Hour", Double(h.hour)))
                        .foregroundStyle(Color.white.opacity(0.18))
                        .annotation(position: .top, spacing: 4,
                                    overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                            ChartTooltip(title: "\(Self.hourName(h.hour)) – \(Self.hourName((h.hour + 1) % 24))",
                                         lines: [(nil, formatMinutes(Int(h.minutes)))])
                        }
                }
            }
            .chartXScale(domain: -0.5...23.5)
            .chartXSelection(value: $selected)
            .chartXAxis {
                AxisMarks(values: [0.0, 6, 12, 18]) { value in
                    AxisValueLabel {
                        if let h = value.as(Double.self) { Text(Self.hourLabel(Int(h))) }
                    }
                    .foregroundStyle(Theme.ink3)
                }
            }
            .chartYAxis { MinutesAxis() }
            .frame(height: 170)
        }
    }
}

// MARK: - Weekday

private struct WeekdayCard: View {
    let stats: FocusStats

    var body: some View {
        let best = stats.bestWeekday?.index

        ChartCard(
            title: "By weekday",
            subtitle: "Average minutes on each day of the week",
            caption: stats.bestWeekday.map { "Strongest on \($0.name)s, averaging \(formatMinutes(Int($0.average.rounded())))." },
            rows: stats.byWeekday.map {
                DataRow(label: $0.name, value: "\(formatMinutes(Int($0.average.rounded()))) avg · \(formatMinutes($0.total)) total")
            }
        ) {
            Chart(stats.byWeekday) { d in
                BarMark(x: .value("Day", d.short), y: .value("Average", d.average), width: .ratio(0.55))
                    .foregroundStyle(d.index == best ? StatsColors.grown : StatsColors.muted)
                    .cornerRadius(3)
                    .annotation(position: .top, spacing: 4) {
                        if d.index == best {
                            Text(formatMinutes(Int(d.average.rounded())))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Theme.ink2)
                        }
                    }
            }
            .chartXAxis {
                AxisMarks { _ in AxisValueLabel().foregroundStyle(Theme.ink3) }
            }
            .chartYAxis { MinutesAxis() }
            .frame(height: 170)
        }
    }
}

// MARK: - Session lengths

private struct LengthsCard: View {
    let stats: FocusStats

    var body: some View {
        let top = stats.lengths.max { $0.count < $1.count }
        let hasData = (top?.count ?? 0) > 0

        ChartCard(
            title: "Session lengths",
            subtitle: "Grown trees by length (minutes)",
            caption: hasData ? top.map { "Most sessions run \($0.label) minutes." } : "No grown trees in this period.",
            rows: stats.lengths.map { DataRow(label: "\($0.label) min", value: "\($0.count)") }
        ) {
            Chart(stats.lengths) { l in
                BarMark(x: .value("Length", l.label), y: .value("Trees", l.count), width: .ratio(0.55))
                    .foregroundStyle(StatsColors.grown)
                    .cornerRadius(3)
                    .annotation(position: .top, spacing: 4) {
                        if hasData && l.label == top?.label {
                            Text("\(l.count)").font(.system(size: 11, weight: .medium)).foregroundStyle(Theme.ink2)
                        }
                    }
            }
            .chartXAxis {
                AxisMarks { _ in AxisValueLabel().foregroundStyle(Theme.ink3) }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 1)).foregroundStyle(StatsColors.grid)
                    AxisValueLabel().foregroundStyle(Theme.ink3)
                }
            }
            .frame(height: 160)
        }
    }
}

// MARK: - Completion trend

private struct CompletionCard: View {
    let stats: FocusStats

    var body: some View {
        let weeks = stats.weeklyCompletion.filter { $0.rate != nil }
        let last = weeks.last

        ChartCard(
            title: "Completion rate",
            subtitle: "Share of sessions that grew a tree · last 12 weeks",
            caption: last.flatMap { w in w.rate.map { "Week of \(w.label): \(Int(($0 * 100).rounded()))% of \(w.sessions) session\(w.sessions == 1 ? "" : "s")." } },
            rows: stats.weeklyCompletion.reversed().map { w in
                DataRow(label: "Week of \(w.label)",
                        value: w.rate.map { "\(Int(($0 * 100).rounded()))% · \(w.grown)/\(w.sessions)" } ?? "no sessions")
            }
        ) {
            if weeks.isEmpty {
                Text("No sessions in the last 12 weeks.").font(.system(size: 14)).foregroundStyle(Theme.ink3)
                    .frame(maxWidth: .infinity, minHeight: 80)
            } else {
                Chart(weeks) { w in
                    let pct = (w.rate ?? 0) * 100
                    LineMark(x: .value("Week", w.label), y: .value("Completion", pct))
                        .foregroundStyle(StatsColors.grown)
                        .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    PointMark(x: .value("Week", w.label), y: .value("Completion", pct))
                        .symbol {
                            Circle().fill(StatsColors.grown).frame(width: 8, height: 8)
                                .overlay(Circle().stroke(Color(hex: 0x2A1119), lineWidth: 2))
                        }
                        .annotation(position: .top, spacing: 6) {
                            if w.id == last?.id {
                                Text("\(Int(pct.rounded()))%").font(.system(size: 11, weight: .medium)).foregroundStyle(Theme.ink2)
                            }
                        }
                }
                .chartYScale(domain: 0...100)
                .chartYAxis {
                    AxisMarks(position: .leading, values: [0, 50, 100]) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 1)).foregroundStyle(StatsColors.grid)
                        AxisValueLabel { if let v = value.as(Int.self) { Text("\(v)%") } }
                            .foregroundStyle(Theme.ink3)
                    }
                }
                .chartXAxis {
                    AxisMarks(values: weeks.enumerated().compactMap { i, w in
                        (weeks.count - 1 - i) % 3 == 0 ? w.label : nil
                    }) { _ in
                        AxisValueLabel().foregroundStyle(Theme.ink3)
                    }
                }
                .frame(height: 170)
            }
        }
    }
}

// MARK: - Consistency heatmap

private struct HeatmapCard: View {
    let stats: FocusStats
    @State private var selected: HeatCell?

    private static let dayFormat: DateFormatter = {
        let f = DateFormatter()
        f.timeZone = NYC.timeZone
        f.dateFormat = "EEE, MMM d"
        return f
    }()

    /// 0 → empty; then five steps of the green ramp.
    static func color(for minutes: Int) -> Color {
        switch minutes {
        case 0: StatsColors.empty
        case 1..<30: StatsColors.ramp[0]
        case 30..<60: StatsColors.ramp[1]
        case 60..<120: StatsColors.ramp[2]
        case 120..<180: StatsColors.ramp[3]
        default: StatsColors.ramp[4]
        }
    }

    var body: some View {
        let days = stats.heatmap.flatMap { $0 }.filter { !$0.future }
        let active = days.filter { $0.minutes > 0 }

        ChartCard(
            title: "Consistency",
            subtitle: "Every day of the last 18 weeks · tap a day",
            caption: "Focused on \(active.count) of \(days.count) days.",
            rows: active.reversed().map { DataRow(label: Self.dayFormat.string(from: $0.date), value: formatMinutes($0.minutes)) }
        ) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 6) {
                    VStack(spacing: 3) {
                        ForEach(["M", "", "W", "", "F", "", "S"].indices, id: \.self) { i in
                            Text(["M", "", "W", "", "F", "", "S"][i])
                                .font(.system(size: 9))
                                .foregroundStyle(Theme.ink3)
                                .frame(height: 13)
                        }
                    }
                    HStack(spacing: 3) {
                        ForEach(stats.heatmap.indices, id: \.self) { w in
                            VStack(spacing: 3) {
                                ForEach(stats.heatmap[w]) { cell in
                                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                                        .fill(cell.future ? Color.clear : Self.color(for: cell.minutes))
                                        .overlay {
                                            if selected?.id == cell.id {
                                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                                    .strokeBorder(Theme.ink, lineWidth: 1.5)
                                            }
                                        }
                                        .frame(height: 13)
                                        .contentShape(Rectangle())
                                        .onTapGesture {
                                            guard !cell.future else { return }
                                            Haptics.tick()
                                            selected = selected?.id == cell.id ? nil : cell
                                        }
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }

                HStack {
                    if let cell = selected {
                        Text("\(Self.dayFormat.string(from: cell.date)) · \(cell.minutes == 0 ? "no focus" : formatMinutes(cell.minutes))")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Theme.ink)
                    }
                    Spacer()
                    HStack(spacing: 3) {
                        Text("Less").padding(.trailing, 2)
                        ForEach([0, 15, 45, 90, 150, 200], id: \.self) { m in
                            RoundedRectangle(cornerRadius: 2).fill(Self.color(for: m)).frame(width: 10, height: 10)
                        }
                        Text("More").padding(.leading, 2)
                    }
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.ink3)
                    .accessibilityHidden(true)
                }
            }
        }
    }
}

// MARK: - Records

private struct RecordsCard: View {
    let records: Records

    private static let date: DateFormatter = {
        let f = DateFormatter()
        f.timeZone = NYC.timeZone
        f.dateFormat = "MMM d, yyyy"
        return f
    }()

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Records").font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.ink)
                    Text("All time").font(.system(size: 12)).foregroundStyle(Theme.ink3)
                }
                VStack(spacing: 0) {
                    row("trophy", "Longest session", records.longestSession.map { formatMinutes($0.minutes) },
                        records.longestSession.map { Self.date.string(from: $0.date) })
                    divider
                    row("sun.max", "Best day", records.bestDay.map { formatMinutes($0.minutes) },
                        records.bestDay.map { Self.date.string(from: $0.date) })
                    divider
                    row("tree", "Most trees in a day", records.mostTreesInDay.map { "\($0.count)" },
                        records.mostTreesInDay.map { Self.date.string(from: $0.date) })
                    divider
                    row("hourglass", "Total focus", formatMinutes(records.totalMinutes),
                        "\(records.totalGrown) grown · \(records.totalWithered) withered")
                    divider
                    row("leaf", "First session", records.firstSession.map { Self.date.string(from: $0) }, nil)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var divider: some View { Rectangle().fill(Theme.line).frame(height: 1).padding(.leading, 34) }

    private func row(_ icon: String, _ label: String, _ value: String?, _ note: String?) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(Theme.rose)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.system(size: 15)).foregroundStyle(Theme.ink)
                if let note { Text(note).font(.system(size: 12)).foregroundStyle(Theme.ink3) }
            }
            Spacer()
            Text(value ?? "—").font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.ink)
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }
}
