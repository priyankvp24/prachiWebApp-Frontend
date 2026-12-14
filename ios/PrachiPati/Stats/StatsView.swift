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
    static let surface = Color(hex: 0x2A1119)
    static let ramp: [Color] = [0x2A5A3D, 0x357A50, 0x4BAA76, 0x78C997, 0xB4E6C4].map { Color(hex: $0) }

    // Decorative chapter glows (atmosphere only, never data).
    static let glowRose = Theme.rose
    static let glowGreen = Color(hex: 0x4BAA76)
    static let glowAmber = Color(hex: 0xF2B36B)
    static let glowViolet = Color(hex: 0x9A84E6)
}

// MARK: - The journey

/// Stats as a scrolling story: each chapter opens with a sentence written
/// from her own numbers, then shows the picture behind it.
struct StatsView: View {
    @Environment(GardenModel.self) private var garden
    @Environment(StudyPlan.self) private var plan
    @State private var period: StatsPeriod = .week

    var body: some View {
        let stats = FocusStats.compute(trees: garden.forest, period: period)

        ScrollView {
            VStack(alignment: .leading, spacing: 64) {
                opening

                if garden.forest.isEmpty {
                    emptyState
                } else {
                    Group {
                        Chapter(number: 1, eyebrow: "The headline", title: Story.headline(stats), glow: StatsColors.glowRose) {
                            HeroDial(stats: stats)
                        }
                        Chapter(number: 2, eyebrow: "Your forest", title: Story.forest(stats), glow: StatsColors.glowGreen) {
                            ForestPanel(trees: stats.periodTrees)
                        }
                        Chapter(number: 3, eyebrow: "Board prep", title: BoardPrep.title(stats.periodTrees, plan), glow: StatsColors.glowViolet) {
                            BoardPrepCard(trees: stats.periodTrees)
                        }
                        Chapter(number: 4, eyebrow: "In numbers", title: Story.numbers(stats), glow: StatsColors.glowAmber) {
                            KPIGrid(stats: stats)
                        }
                        Chapter(number: 5, eyebrow: "Momentum", title: Story.momentum(stats), glow: StatsColors.glowGreen) {
                            OverTimeCard(stats: stats)
                        }
                        Chapter(number: 6, eyebrow: "Rhythm of the day", title: Story.rhythm(stats), glow: StatsColors.glowAmber) {
                            RadialClockCard(stats: stats)
                        }
                    }
                    Group {
                        Chapter(number: 7, eyebrow: "Your week", title: Story.week(stats), glow: StatsColors.glowViolet) {
                            WeekdayCard(stats: stats)
                        }
                        Chapter(number: 8, eyebrow: "Staying power", title: Story.stamina(stats), glow: StatsColors.glowGreen) {
                            VStack(spacing: 14) {
                                LengthsCard(stats: stats)
                                CompletionCard(stats: stats)
                            }
                        }
                        Chapter(number: 9, eyebrow: "Consistency", title: Story.consistency(stats), glow: StatsColors.glowRose) {
                            VStack(spacing: 14) {
                                StreakBanner(current: stats.currentStreak, best: stats.bestStreak)
                                HeatmapCard(stats: stats)
                            }
                        }
                        Chapter(number: 10, eyebrow: "Milestones", title: "The moments worth remembering.", glow: StatsColors.glowAmber) {
                            MilestoneTimeline(records: stats.records, bestStreak: stats.bestStreak)
                        }
                        Closing()
                    }
                }
            }
            .id(period) // replay the journey when the period changes
            .padding(.horizontal, 20)
            .padding(.bottom, 60)
        }
        .scrollIndicators(.hidden)
        .background(WineBackground())
        .animation(Theme.easeOut, value: period)
    }

    private var opening: some View {
        VStack(alignment: .leading, spacing: 14) {
            Eyebrow(text: "Stats").reveal(0)
            PageTitle(title: "Your focus", accent: "story", size: 42).reveal(1)
            Text(Story.range(period))
                .font(.system(size: 15, weight: .light))
                .foregroundStyle(Theme.ink2)
                .reveal(2)
            periodPicker
                .padding(.top, 8)
                .reveal(3)
        }
        .padding(.top, 12)
    }

    /// One filter row; it scopes the story, except cards marked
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
                        .padding(.vertical, 9)
                        .background(on ? Theme.ink : Color.white.opacity(0.06), in: Capsule())
                        .overlay(Capsule().strokeBorder(on ? Color.clear : Theme.line))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            TreeGlyph(kind: .sprout)
                .scaleEffect(2.2, anchor: TreeGlyph.baseAnchor)
                .frame(height: 110)
            Text("Your story starts with one tree")
                .font(.display(26, weight: .light))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
            Text("Plant a tree in the Garden. Every session becomes part of this page: when, how long, and how often.")
                .font(.system(size: 15, weight: .light))
                .foregroundStyle(Theme.ink2)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 20)
        .reveal(4)
    }
}

// MARK: - Story sentences (written from the data)

private enum Story {
    static func range(_ p: StatsPeriod) -> String {
        switch p {
        case .week: "The last 7 days, told in trees."
        case .month: "The last 30 days, told in trees."
        case .year: "The last 12 months, told in trees."
        case .all: "Everything so far, told in trees."
        }
    }

    static func phrase(_ p: StatsPeriod) -> String {
        switch p {
        case .week: "in the last 7 days"
        case .month: "in the last 30 days"
        case .year: "in the last 12 months"
        case .all: "so far"
        }
    }

    static func plural(_ n: Int, _ word: String) -> String { "\(n) \(word)\(n == 1 ? "" : "s")" }

    static func headline(_ s: FocusStats) -> String {
        s.totalMinutes == 0
            ? "A quiet stretch: no sessions \(phrase(s.period))."
            : "You focused for \(formatMinutes(s.totalMinutes)) \(phrase(s.period))."
    }

    static func forest(_ s: FocusStats) -> String {
        if s.sessions == 0 { return "No new trees \(phrase(s.period)) — the forest is resting." }
        let grew = "\(plural(s.grown, "oak")) grew"
        return s.withered > 0 ? "\(grew), and \(s.withered) withered along the way." : "\(grew), and not one withered."
    }

    static func numbers(_ s: FocusStats) -> String {
        guard let avg = s.averageSession, let rate = s.completionRate else { return "The shape of your sessions." }
        return "Sessions average \(formatMinutes(avg)), and \(Int((rate * 100).rounded()))% of them grow into oaks."
    }

    static func momentum(_ s: FocusStats) -> String {
        guard let perDay = s.averagePerFocusDay else { return "Momentum builds one day at a time." }
        return "\(plural(s.focusDays, "focus day")), about \(formatMinutes(perDay)) on each."
    }

    static func rhythm(_ s: FocusStats) -> String {
        guard let peak = s.peakHour else { return "Your rhythm will show here after a few sessions." }
        return "You come alive around \(RadialClock.hourName(peak.hour))."
    }

    static func week(_ s: FocusStats) -> String {
        guard let best = s.bestWeekday else { return "Every day is a fresh start." }
        return "\(best.name)s are your strongest."
    }

    static func stamina(_ s: FocusStats) -> String {
        guard let top = s.lengths.max(by: { $0.count < $1.count }), top.count > 0 else {
            return "Staying power grows with every session."
        }
        return "Most sessions run \(top.label) minutes."
    }

    static func consistency(_ s: FocusStats) -> String {
        if s.currentStreak > 1 { return "\(s.currentStreak) days in a row — keep it going." }
        if s.currentStreak == 1 { return "A streak has started. Come back tomorrow." }
        if s.bestStreak > 0 { return "Your best run is \(plural(s.bestStreak, "day")) in a row." }
        return "Every streak starts with one tree."
    }
}

// MARK: - Chapter shell

/// Numbered chapter with a data-written title, a soft ambient glow, and a
/// gentle settle-in as it scrolls into view.
private struct Chapter<Content: View>: View {
    let number: Int
    let eyebrow: String
    let title: String
    let glow: Color
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 10) {
                Text(String(format: "%02d", number))
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Theme.rose)
                Rectangle().fill(Theme.rose.opacity(0.45)).frame(width: 22, height: 1)
                Eyebrow(text: eyebrow)
            }
            Text(title)
                .font(.display(27, weight: .light))
                .foregroundStyle(Theme.ink)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
            content
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .topLeading) {
            Circle()
                .fill(glow.opacity(0.20))
                .frame(width: 340, height: 340)
                .blur(radius: 90)
                .offset(x: -90, y: -110)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .scrollTransition(.animated(.timingCurve(0.22, 1, 0.36, 1, duration: 0.7))) { view, phase in
            view
                .opacity(phase.isIdentity ? 1 : 0.2)
                .scaleEffect(phase.isIdentity ? 1 : 0.97, anchor: .top)
                .offset(y: phase == .bottomTrailing ? 28 : 0)
        }
    }
}

// MARK: - 01 Headline dial

/// The garden dial, retold: the ring is the completion rate, the oak grows
/// with the period's focus time, and the figure counts up.
private struct HeroDial: View {
    let stats: FocusStats
    @State private var shown = false

    private var treeScale: CGFloat {
        let hours = Double(stats.totalMinutes) / 60
        return 1.0 + CGFloat(min(hours / 10, 1)) * 1.1
    }

    var body: some View {
        let rate = stats.completionRate ?? 0

        VStack(spacing: 22) {
            ZStack {
                Circle()
                    .fill(.white.opacity(0.06))
                    .frame(width: 262, height: 262)
                Circle()
                    .stroke(.white.opacity(0.10), lineWidth: 10)
                    .frame(width: 236, height: 236)
                Circle()
                    .trim(from: 0, to: shown ? rate : 0)
                    .stroke(StatsColors.grown, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 236, height: 236)

                MiniScene()
                    .frame(width: 196, height: 196)

                TreeGlyph(kind: .tree(.oak, minutes: stats.averageSession ?? 25, sizeMinutes: 60))
                    .scaleEffect(shown ? treeScale : 0.25, anchor: TreeGlyph.baseAnchor)
                    .position(x: 131, y: 131 + 52 - TreeGlyph.base.y + TreeGlyph.size.height / 2)
                    .opacity(stats.grown > 0 ? 1 : 0)
                if stats.grown == 0 {
                    TreeGlyph(kind: .sprout)
                        .scaleEffect(1.6, anchor: TreeGlyph.baseAnchor)
                        .position(x: 131, y: 131 + 52 - TreeGlyph.base.y + TreeGlyph.size.height / 2)
                }
            }
            .frame(width: 262, height: 262)
            .frame(maxWidth: .infinity)
            .accessibilityElement()
            .accessibilityLabel("Completion rate \(Int((rate * 100).rounded())) percent")

            VStack(spacing: 6) {
                CountingMinutes(value: shown ? Double(stats.totalMinutes) : 0)
                    .font(.system(size: 58, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text("of focus · \(stats.period.label.lowercased())")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.ink3)
                if let previous = stats.previousMinutes, let comparison = stats.period.comparison {
                    delta(current: stats.totalMinutes, previous: previous, comparison: comparison)
                        .padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity)

            if stats.totalMinutes > 0 {
                VStack(alignment: .leading, spacing: 10) {
                    SplitBar(grown: stats.grownMinutes, withered: stats.witheredMinutes)
                    HStack(spacing: 16) {
                        LegendKey(color: StatsColors.grown, text: "Grown \(formatMinutes(stats.grownMinutes))")
                        LegendKey(color: StatsColors.withered, text: "Withered \(formatMinutes(stats.witheredMinutes))")
                        Spacer(minLength: 0)
                    }
                    Text("The ring shows completion: \(Int((rate * 100).rounded()))% of sessions grew into oaks.")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.ink3)
                }
            }
        }
        .onAppear {
            withAnimation(.timingCurve(0.22, 1, 0.36, 1, duration: 1.8)) { shown = true }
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
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.white.opacity(0.06), in: Capsule())
    }
}

/// Cream disc with a soil mound, like the Garden dial.
private struct MiniScene: View {
    var body: some View {
        Canvas { ctx, size in
            let r = min(size.width, size.height) / 2
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let disc = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
            ctx.fill(disc, with: .radialGradient(
                Gradient(colors: [Color(hex: 0xFDF7E6), Color(hex: 0xEEDFBD)]),
                center: CGPoint(x: c.x, y: c.y - r * 0.32), startRadius: 0, endRadius: r * 1.45
            ))
            ctx.clip(to: disc)
            func ell(_ dx: CGFloat, _ dy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: c.x + dx - rx, y: c.y + dy - ry, width: rx * 2, height: ry * 2))
            }
            let k = r / 112
            ctx.fill(ell(0, 118 * k, 160 * k, 78 * k), with: .color(Color(hex: 0x6F4529)))
            ctx.fill(ell(0, 100 * k, 118 * k, 50 * k), with: .color(Color(hex: 0x9B6A45)))
            ctx.fill(ell(0, 82 * k, 84 * k, 26 * k), with: .color(Color(hex: 0xC39064)))
            ctx.fill(ell(0, 66 * k, 52 * k, 9 * k), with: .color(Color(hex: 0x86C25E, opacity: 0.9)))
        }
        .shadow(color: .black.opacity(0.35), radius: 18, y: 12)
    }
}

/// Counts up from 0 when its value animates.
private struct CountingMinutes: View, Animatable {
    var value: Double
    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(formatMinutes(Int(value.rounded())))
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

// MARK: - 02 Forest

private struct ForestPanel: View {
    let trees: [Tree]
    @State private var selected: Tree?

    var body: some View {
        Group {
            if trees.isEmpty {
                Text("Plant a tree and it will appear here.")
                    .font(.system(size: 15, weight: .light))
                    .foregroundStyle(.white.opacity(0.75))
                    .frame(maxWidth: .infinity, minHeight: 140)
            } else {
                VStack(spacing: 10) {
                    IsometricForestView(trees: trees) { selected = $0 }
                    Text("Tap any tree to see its story.")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
        }
        .padding(EdgeInsets(top: 18, leading: 10, bottom: 14, trailing: 10))
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0x5CBF9E), Color(hex: 0x2F8A74)], startPoint: .top, endPoint: .bottom))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(RadialGradient(colors: [.white.opacity(0.16), .clear], center: .top, startRadius: 0, endRadius: 320))
                .allowsHitTesting(false)
        )
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: Color(hex: 0x05231B, opacity: 0.55), radius: 26, y: 18)
        .sheet(item: $selected) { TreeDetailSheet(tree: $0) }
    }
}

// MARK: - 03 In numbers

private struct KPIGrid: View {
    let stats: FocusStats

    var body: some View {
        let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
        LazyVGrid(columns: columns, spacing: 10) {
            StatTile(label: "Trees grown", value: "\(stats.grown)", note: Story.plural(stats.sessions, "session"), icon: "leaf")
            StatTile(label: "Completion rate",
                     value: stats.completionRate.map { "\(Int(($0 * 100).rounded()))%" } ?? "—",
                     note: "\(stats.withered) withered", icon: "checkmark.circle")
            StatTile(label: "Average session", value: stats.averageSession.map(formatMinutes) ?? "—",
                     note: "grown trees", icon: "timer")
            StatTile(label: "Longest session", value: stats.longestSession.map(formatMinutes) ?? "—",
                     note: "this period", icon: "arrow.up.to.line")
            StatTile(label: "Focus days", value: "\(stats.focusDays)", note: "of \(stats.daysInPeriod) days", icon: "calendar")
            StatTile(label: "Per focus day", value: stats.averagePerFocusDay.map(formatMinutes) ?? "—",
                     note: "on average", icon: "sun.max")
            StatTile(label: "Gave up after", value: stats.averageGiveUp.map(formatMinutes) ?? "—",
                     note: "average, withered", icon: "wind")
            StatTile(label: "Sessions a day",
                     value: stats.daysInPeriod == 0 ? "—" : String(format: "%.1f", Double(stats.sessions) / Double(stats.daysInPeriod)),
                     note: "including rest days", icon: "repeat")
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
                if let icon { Image(systemName: icon).font(.system(size: 11)).foregroundStyle(Theme.rose) }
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
    let rows: [DataRow]
    @ViewBuilder var content: Content
    @State private var showData = false

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title).font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.ink)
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
        .background(StatsColors.surface.opacity(0.96), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Theme.line))
    }
}

/// Shared y axis: hairline solid grid, recessive labels in minutes.
private func minutesAxis() -> some AxisContent {
    AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
        AxisGridLine(stroke: StrokeStyle(lineWidth: 1)).foregroundStyle(StatsColors.grid)
        AxisValueLabel {
            if let v = value.as(Double.self) { Text(formatMinutes(Int(v))) }
        }
        .foregroundStyle(Theme.ink3)
    }
}

// MARK: - 04 Momentum

private struct OverTimeCard: View {
    let stats: FocusStats
    @State private var selected: String?
    @State private var grown = false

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
        let k: Double = grown ? 1 : 0

        ChartCard(
            title: "Focus over time",
            subtitle: "Minutes per \(unit) · tap a bar",
            rows: stats.buckets.reversed().map {
                DataRow(label: $0.longLabel,
                        value: "\(formatMinutes($0.grownMinutes)) grown · \(formatMinutes($0.witheredMinutes)) withered")
            }
        ) {
            Chart {
                ForEach(stats.buckets) { b in
                    BarMark(x: .value("Period", b.key), y: .value("Minutes", Double(b.grownMinutes) * k), width: barWidth)
                        .foregroundStyle(by: .value("Result", "Grown"))
                        .cornerRadius(3)
                    BarMark(x: .value("Period", b.key), y: .value("Minutes", Double(b.witheredMinutes) * k), width: barWidth)
                        .foregroundStyle(by: .value("Result", "Withered"))
                        .cornerRadius(3)
                }
                if avg > 0 && grown {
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
            .chartYAxis { minutesAxis() }
            .frame(height: 220)
            .onAppear { withAnimation(.timingCurve(0.22, 1, 0.36, 1, duration: 1.1).delay(0.15)) { grown = true } }
        }
    }
}

// MARK: - 05 Rhythm of the day

private struct RadialClockCard: View {
    let stats: FocusStats
    @State private var selected: Int?

    var body: some View {
        ChartCard(
            title: "Around the clock",
            subtitle: "Minutes in each hour (New York time) · tap an hour",
            rows: stats.byHour.filter { $0.minutes > 0 }.map {
                DataRow(label: "\(RadialClock.hourName($0.hour)) – \(RadialClock.hourName(($0.hour + 1) % 24))",
                        value: formatMinutes(Int($0.minutes)))
            }
        ) {
            RadialClock(hours: stats.byHour, peak: stats.peakHour?.hour, selected: $selected)
                .frame(maxWidth: .infinity)
        }
    }
}

/// A 24-hour clock face: one bar per hour, longer where more focus happened.
/// Midnight at the top, noon at the bottom; the peak hour is highlighted.
struct RadialClock: View {
    let hours: [HourStat]
    let peak: Int?
    @Binding var selected: Int?
    @State private var grow = false

    private let inner: CGFloat = 56
    private let maxLength: CGFloat = 60
    private let side: CGFloat = 280

    static func hourName(_ h: Int) -> String {
        switch h {
        case 0: "midnight"
        case 12: "noon"
        default: h < 12 ? "\(h) AM" : "\(h - 12) PM"
        }
    }

    var body: some View {
        let maxValue = max(hours.map(\.minutes).max() ?? 0, 1)
        let focus = selected ?? peak

        ZStack {
            Circle().stroke(StatsColors.grid, lineWidth: 1)
                .frame(width: (inner + maxLength) * 2, height: (inner + maxLength) * 2)
            Circle().stroke(StatsColors.grid, lineWidth: 1)
                .frame(width: (inner + maxLength / 2) * 2, height: (inner + maxLength / 2) * 2)

            ForEach(hours) { h in
                let length = h.minutes <= 0 ? 3 : max(6, maxLength * CGFloat(h.minutes / maxValue))
                let current = grow ? length : 3
                Capsule()
                    .fill(h.hour == peak ? StatsColors.grown : (h.hour == selected ? Theme.ink2 : StatsColors.muted))
                    .frame(width: 7, height: current)
                    .offset(y: -(inner + current / 2))
                    .rotationEffect(.degrees((Double(h.hour) + 0.5) / 24 * 360))
                    .animation(.timingCurve(0.22, 1, 0.36, 1, duration: 0.9).delay(Double(h.hour) * 0.025), value: grow)
            }

            // Hour labels
            Group {
                Text("12a").offset(y: -(inner + maxLength + 14))
                Text("6a").offset(x: inner + maxLength + 16)
                Text("12p").offset(y: inner + maxLength + 14)
                Text("6p").offset(x: -(inner + maxLength + 16))
            }
            .font(.system(size: 11))
            .foregroundStyle(Theme.ink3)

            // Centre readout
            VStack(spacing: 2) {
                Image(systemName: icon(for: focus))
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.rose)
                if let focus, let h = hours.first(where: { $0.hour == focus }) {
                    Text(Self.hourName(focus).capitalized)
                        .font(.display(19))
                        .foregroundStyle(Theme.ink)
                    Text(selected == nil ? "peak · \(formatMinutes(Int(h.minutes)))" : formatMinutes(Int(h.minutes)))
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.ink3)
                } else {
                    Text("No data").font(.system(size: 12)).foregroundStyle(Theme.ink3)
                }
            }
            .frame(width: inner * 1.7)
        }
        .frame(width: side, height: side)
        .contentShape(Circle())
        .gesture(SpatialTapGesture().onEnded { tap in
            let dx = tap.location.x - side / 2, dy = tap.location.y - side / 2
            guard hypot(dx, dy) > inner - 12 else { selected = nil; return }
            var deg = Double(atan2(dx, -dy)) * 180 / .pi
            if deg < 0 { deg += 360 }
            let hour = min(23, Int(deg / 15))
            Haptics.tick()
            selected = selected == hour ? nil : hour
        })
        .onAppear { grow = true }
        .accessibilityElement()
        .accessibilityLabel(peak.map { "Most focus around \(Self.hourName($0))" } ?? "No focus data yet")
    }

    private func icon(for hour: Int?) -> String {
        guard let hour else { return "clock" }
        switch hour {
        case 5..<8: return "sunrise"
        case 8..<17: return "sun.max"
        case 17..<20: return "sunset"
        default: return "moon.stars"
        }
    }
}

// MARK: - 06 Weekday

private struct WeekdayCard: View {
    let stats: FocusStats
    @State private var grown = false

    var body: some View {
        let best = stats.bestWeekday?.index
        let k: Double = grown ? 1 : 0

        ChartCard(
            title: "By weekday",
            subtitle: "Average minutes on each day of the week",
            rows: stats.byWeekday.map {
                DataRow(label: $0.name, value: "\(formatMinutes(Int($0.average.rounded()))) avg · \(formatMinutes($0.total)) total")
            }
        ) {
            Chart(stats.byWeekday) { d in
                BarMark(x: .value("Day", d.short), y: .value("Average", d.average * k), width: .ratio(0.55))
                    .foregroundStyle(d.index == best ? StatsColors.grown : StatsColors.muted)
                    .cornerRadius(3)
                    .annotation(position: .top, spacing: 4) {
                        if d.index == best && grown {
                            Text(formatMinutes(Int(d.average.rounded())))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Theme.ink2)
                        }
                    }
            }
            .chartXAxis {
                AxisMarks { _ in AxisValueLabel().foregroundStyle(Theme.ink3) }
            }
            .chartYAxis { minutesAxis() }
            .frame(height: 170)
            .onAppear { withAnimation(.timingCurve(0.22, 1, 0.36, 1, duration: 1.0).delay(0.15)) { grown = true } }
        }
    }
}

// MARK: - 07 Staying power

private struct LengthsCard: View {
    let stats: FocusStats
    @State private var grown = false

    var body: some View {
        let top = stats.lengths.max { $0.count < $1.count }
        let hasData = (top?.count ?? 0) > 0
        let k: Double = grown ? 1 : 0

        ChartCard(
            title: "Session lengths",
            subtitle: "Grown trees by length, in minutes",
            rows: stats.lengths.map { DataRow(label: "\($0.label) min", value: "\($0.count)") }
        ) {
            Chart(stats.lengths) { l in
                BarMark(x: .value("Length", l.label), y: .value("Trees", Double(l.count) * k), width: .ratio(0.55))
                    .foregroundStyle(StatsColors.grown)
                    .cornerRadius(3)
                    .annotation(position: .top, spacing: 4) {
                        if hasData && grown && l.label == top?.label {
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
            .onAppear { withAnimation(.timingCurve(0.22, 1, 0.36, 1, duration: 1.0).delay(0.15)) { grown = true } }
        }
    }
}

private struct CompletionCard: View {
    let stats: FocusStats

    var body: some View {
        let weeks = stats.weeklyCompletion.filter { $0.rate != nil }
        let last = weeks.last

        ChartCard(
            title: "Completion rate",
            subtitle: "Share of sessions that grew a tree · last 12 weeks",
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
                    AreaMark(x: .value("Week", w.label), y: .value("Completion", pct))
                        .foregroundStyle(LinearGradient(colors: [StatsColors.grown.opacity(0.18), StatsColors.grown.opacity(0)],
                                                        startPoint: .top, endPoint: .bottom))
                        .interpolationMethod(.monotone)
                    LineMark(x: .value("Week", w.label), y: .value("Completion", pct))
                        .foregroundStyle(StatsColors.grown)
                        .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                        .interpolationMethod(.monotone)
                    PointMark(x: .value("Week", w.label), y: .value("Completion", pct))
                        .symbol {
                            Circle().fill(StatsColors.grown).frame(width: 8, height: 8)
                                .overlay(Circle().stroke(StatsColors.surface, lineWidth: 2))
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

// MARK: - 08 Consistency

private struct StreakBanner: View {
    let current: Int
    let best: Int
    @State private var flicker = false

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle().fill(StatsColors.glowAmber.opacity(0.16)).frame(width: 64, height: 64)
                    .scaleEffect(flicker ? 1.06 : 0.94)
                Image(systemName: current > 0 ? "flame.fill" : "flame")
                    .font(.system(size: 28))
                    .foregroundStyle(current > 0 ? StatsColors.glowAmber : Theme.ink3)
            }
            VStack(alignment: .leading, spacing: 2) {
                (Text("\(current)")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                + Text(current == 1 ? " day" : " days")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Theme.ink2))
                Text("current streak · best \(Story.plural(best, "day"))")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.ink3)
            }
            Spacer(minLength: 0)
        }
        .padding(18)
        .background(Theme.glass, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Theme.line))
        .onAppear {
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { flicker = true }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct HeatmapCard: View {
    let stats: FocusStats
    @State private var selected: HeatCell?
    @State private var shown = false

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
            title: "The last 18 weeks",
            subtitle: "Focused on \(active.count) of \(days.count) days · tap a day",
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
                            // Columns fill in from oldest to newest
                            .opacity(shown ? 1 : 0)
                            .animation(.easeOut(duration: 0.4).delay(Double(w) * 0.035), value: shown)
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
            .onAppear { shown = true }
        }
    }
}

// MARK: - 09 Milestones

private struct MilestoneTimeline: View {
    let records: Records
    let bestStreak: Int

    private struct Milestone: Identifiable {
        let id = UUID()
        let icon: String
        let title: String
        let value: String
        let date: Date?
    }

    private static let date: DateFormatter = {
        let f = DateFormatter()
        f.timeZone = NYC.timeZone
        f.dateFormat = "MMM d, yyyy"
        return f
    }()

    private var milestones: [Milestone] {
        var items: [Milestone] = []
        if let first = records.firstSession {
            items.append(Milestone(icon: "leaf", title: "The first tree", value: "Where it all began", date: first))
        }
        if let l = records.longestSession {
            items.append(Milestone(icon: "trophy", title: "Longest session", value: formatMinutes(l.minutes), date: l.date))
        }
        if let b = records.bestDay {
            items.append(Milestone(icon: "sun.max", title: "Best day", value: formatMinutes(b.minutes), date: b.date))
        }
        if let m = records.mostTreesInDay {
            items.append(Milestone(icon: "tree", title: "Most trees in a day", value: Story.plural(m.count, "tree"), date: m.date))
        }
        items.sort { ($0.date ?? .distantFuture) < ($1.date ?? .distantFuture) }
        if bestStreak > 0 {
            items.append(Milestone(icon: "flame", title: "Best streak", value: Story.plural(bestStreak, "day") + " in a row", date: nil))
        }
        items.append(Milestone(icon: "hourglass", title: "All together",
                               value: "\(formatMinutes(records.totalMinutes)) · \(Story.plural(records.totalGrown, "oak"))",
                               date: nil))
        return items
    }

    var body: some View {
        let items = milestones
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { i, m in
                HStack(alignment: .top, spacing: 16) {
                    // Rail with a ringed icon
                    VStack(spacing: 0) {
                        Rectangle().fill(i == 0 ? Color.clear : Theme.line).frame(width: 2, height: 14)
                        ZStack {
                            Circle().fill(Theme.rose.opacity(0.16)).frame(width: 34, height: 34)
                            Image(systemName: m.icon).font(.system(size: 14)).foregroundStyle(Theme.rose)
                        }
                        Rectangle().fill(i == items.count - 1 ? Color.clear : Theme.line).frame(width: 2)
                            .frame(maxHeight: .infinity)
                    }
                    .frame(width: 34)

                    VStack(alignment: .leading, spacing: 3) {
                        if let d = m.date {
                            Text(Self.date.string(from: d).uppercased())
                                .font(.system(size: 10, weight: .medium))
                                .tracking(1.5)
                                .foregroundStyle(Theme.ink3)
                        }
                        Text(m.title).font(.system(size: 15)).foregroundStyle(Theme.ink2)
                        Text(m.value).font(.display(22)).foregroundStyle(Theme.ink)
                    }
                    .padding(.top, 14)
                    .padding(.bottom, 18)
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

// MARK: - Closing

private struct Closing: View {
    @State private var sway = false
    @State private var quote = GardenModel.quotes.randomElement() ?? "Keep growing."

    var body: some View {
        VStack(spacing: 18) {
            TreeGlyph(kind: .sprout)
                .scaleEffect(1.8, anchor: TreeGlyph.baseAnchor)
                .rotationEffect(.degrees(sway ? 3 : -3), anchor: TreeGlyph.baseAnchor)
                .frame(height: 90)
            Text("“\(quote)”")
                .font(.display(22, weight: .light).italic())
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
            Text("Keep growing.")
                .font(.system(size: 13))
                .foregroundStyle(Theme.ink3)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 10)
        .onAppear {
            withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) { sway = true }
        }
        .scrollTransition { view, phase in
            view.opacity(phase.isIdentity ? 1 : 0.2)
        }
    }
}

// MARK: - 03 Board prep

private enum BoardPrep {
    struct Row: Identifiable {
        let id: String
        let name: String
        let species: TreeSpecies
        let minutes: Int
        let sessions: Int
        /// NBEO's share of the exam for this area (Part I), as a range of fractions.
        var exam: ClosedRange<Double>? = nil
    }

    /// Minimum tagged time before comparing her split with NBEO's.
    static let enoughMinutes = 60

    static func subjects(_ trees: [Tree], _ plan: StudyPlan) -> [Row] {
        var minutes: [String: Int] = [:], sessions: [String: Int] = [:], names: [String: String] = [:]
        var species: [String: TreeSpecies] = [:]
        for t in trees {
            guard let id = t.subjectID else { continue }
            minutes[id, default: 0] += t.minutes
            sessions[id, default: 0] += 1
            names[id] = plan.name(for: t) ?? t.subject ?? "Subject"
            species[id] = plan.subjects.first(where: { $0.id == id })?.species ?? t.treeSpecies
        }

        if plan.exam.isOfficial {
            // Every NBEO area, in the matrix's order, studied or not
            var rows = plan.subjects.compactMap { s -> Row? in
                guard let c = s.nbeo else { return nil }
                let total = Double(NBEOBlueprint.partIScoredItems)
                return Row(id: s.id, name: s.name, species: s.species, minutes: minutes[s.id] ?? 0,
                           sessions: sessions[s.id] ?? 0,
                           exam: Double(c.items.lowerBound) / total...Double(c.items.upperBound) / total)
            }
            // Anything else she tagged (older subjects, other exams)
            let known = Set(rows.map(\.id))
            rows += minutes.keys.filter { !known.contains($0) }.map {
                Row(id: $0, name: names[$0] ?? "Subject", species: species[$0] ?? .oak,
                    minutes: minutes[$0] ?? 0, sessions: sessions[$0] ?? 0)
            }
            return rows
        }

        return minutes.map { Row(id: $0.key, name: names[$0.key] ?? "Subject", species: species[$0.key] ?? .oak,
                                 minutes: $0.value, sessions: sessions[$0.key] ?? 0) }
            .sorted { $0.minutes > $1.minutes }
    }

    static func disciplines(_ trees: [Tree]) -> [(discipline: NBEODiscipline, minutes: Int)] {
        NBEODiscipline.allCases.map { d in
            (discipline: d, minutes: trees.filter { $0.nbeoDiscipline == d }.reduce(0) { $0 + $1.minutes })
        }
    }

    static func activities(_ trees: [Tree]) -> [(activity: StudyActivity, minutes: Int)] {
        StudyActivity.allCases.map { a in
            (activity: a, minutes: trees.filter { $0.studyActivity == a }.reduce(0) { $0 + $1.minutes })
        }
        .filter { $0.minutes > 0 }
        .sorted { $0.minutes > $1.minutes }
    }

    static func percent(_ x: Double) -> String { "\(Int((x * 100).rounded()))%" }

    static func title(_ trees: [Tree], _ plan: StudyPlan) -> String {
        let rows = subjects(trees, plan)
        let tagged = rows.reduce(0) { $0 + $1.minutes }
        guard tagged > 0 else { return "Pick a subject before planting, and your NBEO prep maps itself here." }

        if plan.exam.isOfficial, tagged >= enoughMinutes {
            // The area furthest below its NBEO share
            let gaps = rows.compactMap { r -> (Row, Double)? in
                guard let exam = r.exam else { return nil }
                return (r, exam.lowerBound - Double(r.minutes) / Double(tagged))
            }
            if let worst = gaps.max(by: { $0.1 < $1.1 }), worst.1 > 0, let exam = worst.0.exam {
                let row = worst.0
                let mid = (exam.lowerBound + exam.upperBound) / 2
                return "\(row.name) needs more time: about \(percent(mid)) of the exam, \(percent(Double(row.minutes) / Double(tagged))) of your study."
            }
            return "Your study time is in step with NBEO’s weighting. Beautifully balanced."
        }
        guard let top = rows.max(by: { $0.minutes < $1.minutes }) else { return "Your NBEO prep, mapped." }
        return "Most of your study went to \(top.name)."
    }
}

private struct BoardPrepCard: View {
    @Environment(StudyPlan.self) private var plan
    let trees: [Tree]
    @State private var grown = false

    var body: some View {
        let rows = BoardPrep.subjects(trees, plan)
        let tagged = rows.reduce(0) { $0 + $1.minutes }
        let official = plan.exam.isOfficial
        let disciplines = BoardPrep.disciplines(trees)
        let disciplineTotal = disciplines.reduce(0) { $0 + $1.minutes }
        let activities = BoardPrep.activities(trees)
        let untagged = trees.filter { $0.subjectID == nil }.reduce(0) { $0 + $1.minutes }
        let share: (Int) -> Double = { tagged == 0 ? 0 : Double($0) / Double(tagged) }

        ChartCard(
            title: "NBEO \(plan.exam.title)",
            subtitle: plan.daysToExam.map { $0 >= 0 ? "\($0) day\($0 == 1 ? "" : "s") to go" : "Your study, by area" }
                ?? (official ? "Your study vs the exam’s weighting" : "Minutes by subject"),
            rows: dataRows(rows: rows, tagged: tagged, official: official, disciplines: disciplines,
                           activities: activities, untagged: untagged)
        ) {
            VStack(alignment: .leading, spacing: 20) {
                if tagged == 0 {
                    Text("Tap “What are you studying?” above the Garden dial to tag a session. Each area grows its own kind of tree.")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.ink2)
                }

                if official {
                    let topics = plan.overallTopicProgress
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Outline covered").font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.ink)
                            Spacer()
                            Text("\(topics.done) of \(topics.total) topics · \(topics.mastered) mastered")
                                .font(.system(size: 12)).monospacedDigit().foregroundStyle(Theme.ink2)
                        }
                        TopicProgressBar(progress: topics, height: 8)
                    }
                    areaComparison(rows: rows, tagged: tagged, share: share)
                    if disciplineTotal > 0 {
                        disciplineComparison(disciplines, total: disciplineTotal)
                    }
                } else if tagged > 0 {
                    rankedList(rows)
                }

                if !activities.isEmpty {
                    activityList(activities)
                }

                if untagged > 0 {
                    Text("\(formatMinutes(untagged)) of focus wasn’t tagged with a subject.")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.ink3)
                }
            }
            .onAppear { grown = true }
        }
    }

    private func dataRows(rows: [BoardPrep.Row], tagged: Int, official: Bool,
                          disciplines: [(discipline: NBEODiscipline, minutes: Int)],
                          activities: [(activity: StudyActivity, minutes: Int)], untagged: Int) -> [DataRow] {
        var out: [DataRow] = []
        for r in rows {
            var parts: [String] = [formatMinutes(r.minutes)]
            if tagged > 0 { parts.append(BoardPrep.percent(Double(r.minutes) / Double(tagged))) }
            if let exam = r.exam {
                parts.append("NBEO \(BoardPrep.percent(exam.lowerBound))–\(BoardPrep.percent(exam.upperBound))")
            }
            out.append(DataRow(label: r.name, value: parts.joined(separator: " · ")))
        }
        if official {
            for d in disciplines {
                let range = d.discipline.percent
                out.append(DataRow(label: d.discipline.name,
                                   value: "\(formatMinutes(d.minutes)) · NBEO \(range.lowerBound)–\(range.upperBound)%"))
            }
        }
        for a in activities {
            out.append(DataRow(label: a.activity.label, value: formatMinutes(a.minutes)))
        }
        if untagged > 0 { out.append(DataRow(label: "No subject", value: formatMinutes(untagged))) }
        return out
    }

    // MARK: Part I: each area vs NBEO's share

    @ViewBuilder
    private func areaComparison(rows: [BoardPrep.Row], tagged: Int, share: @escaping (Int) -> Double) -> some View {
        let scale = CGFloat(max(rows.compactMap { $0.exam?.upperBound }.max() ?? 0.2, rows.map { share($0.minutes) }.max() ?? 0) * 1.08)
        let comparable = tagged >= BoardPrep.enoughMinutes

        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                legendBand
                HStack(spacing: 6) {
                    Capsule().fill(StatsColors.grown).frame(width: 14, height: 6)
                    Text("Your share of study").font(.system(size: 11)).foregroundStyle(Theme.ink3)
                }
            }

            ForEach(NBEOGroup.allCases, id: \.self) { group in
                let groupRows = rows.filter { NBEOBlueprint.condition(forSubjectID: $0.id)?.group == group }
                if !groupRows.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(group.short.uppercased())
                            .font(.system(size: 10, weight: .medium))
                            .tracking(1.4)
                            .foregroundStyle(Theme.ink3)
                            .padding(.top, 4)
                        ForEach(Array(groupRows.enumerated()), id: \.element.id) { i, r in
                            let mine = share(r.minutes)
                            let mineW = CGFloat(mine)
                            let below = comparable && (r.exam.map { mine < $0.lowerBound } ?? false)
                            HStack(spacing: 10) {
                                SpeciesThumb(species: r.species, size: 28)
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack(spacing: 6) {
                                        Text(r.name).font(.system(size: 13)).foregroundStyle(Theme.ink).lineLimit(1)
                                        if below {
                                            Image(systemName: "arrow.down.circle").font(.system(size: 11)).foregroundStyle(Theme.rose)
                                                .accessibilityLabel("below NBEO range")
                                        }
                                        Spacer()
                                        Text(r.minutes == 0 ? "—" : "\(formatMinutes(r.minutes)) · \(BoardPrep.percent(mine))")
                                            .font(.system(size: 12, weight: .medium)).monospacedDigit().foregroundStyle(Theme.ink2)
                                    }
                                    GeometryReader { geo in
                                        let w = geo.size.width
                                        ZStack(alignment: .leading) {
                                            Capsule().fill(Color.white.opacity(0.05))
                                            if let exam = r.exam {
                                                Capsule()
                                                    .fill(StatsColors.grown.opacity(0.22))
                                                    .frame(width: max(4, w * CGFloat(exam.upperBound - exam.lowerBound) / scale))
                                                    .offset(x: w * CGFloat(exam.lowerBound) / scale)
                                            }
                                            Capsule()
                                                .fill(StatsColors.grown)
                                                .frame(width: r.minutes == 0 ? 0 : max(5, w * mineW / scale * (grown ? 1 : 0.02)), height: 5)
                                                .animation(.timingCurve(0.22, 1, 0.36, 1, duration: 0.9).delay(Double(i) * 0.04), value: grown)
                                        }
                                    }
                                    .frame(height: 9)
                                }
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            }

            if !comparable && tagged > 0 {
                Text("After an hour of tagged study, areas below NBEO’s range get a marker.")
                    .font(.system(size: 12)).foregroundStyle(Theme.ink3)
            }
        }
    }

    private var legendBand: some View {
        HStack(spacing: 6) {
            Capsule().fill(StatsColors.grown.opacity(0.22)).frame(width: 18, height: 9)
            Text("NBEO share of the exam").font(.system(size: 11)).foregroundStyle(Theme.ink3)
        }
    }

    // MARK: Part I: disciplines vs NBEO's percentages

    private func disciplineComparison(_ items: [(discipline: NBEODiscipline, minutes: Int)], total: Int) -> some View {
        let scale: CGFloat = 0.45
        return VStack(alignment: .leading, spacing: 10) {
            Text("BY DISCIPLINE")
                .font(.system(size: 10, weight: .medium)).tracking(1.4).foregroundStyle(Theme.ink3)
            ForEach(items, id: \.discipline) { d in
                let mine = CGFloat(d.minutes) / CGFloat(total)
                let lo = CGFloat(d.discipline.percent.lowerBound) / 100, hi = CGFloat(d.discipline.percent.upperBound) / 100
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Image(systemName: d.discipline.icon).font(.system(size: 11)).foregroundStyle(Theme.rose).frame(width: 16)
                        Text(d.discipline.short).font(.system(size: 13)).foregroundStyle(Theme.ink)
                        Spacer()
                        Text("\(BoardPrep.percent(Double(mine))) · NBEO \(d.discipline.percent.lowerBound)–\(d.discipline.percent.upperBound)%")
                            .font(.system(size: 12, weight: .medium)).monospacedDigit().foregroundStyle(Theme.ink2)
                    }
                    GeometryReader { geo in
                        let w = geo.size.width
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.05))
                            Capsule().fill(StatsColors.grown.opacity(0.22))
                                .frame(width: w * (hi - lo) / scale)
                                .offset(x: w * lo / scale)
                            Capsule().fill(StatsColors.grown)
                                .frame(width: d.minutes == 0 ? 0 : max(5, w * min(mine, scale) / scale * (grown ? 1 : 0.02)), height: 5)
                                .animation(.timingCurve(0.22, 1, 0.36, 1, duration: 0.9), value: grown)
                        }
                    }
                    .frame(height: 9)
                }
                .accessibilityElement(children: .combine)
            }
            Text("Share of time tagged with a discipline.")
                .font(.system(size: 11)).foregroundStyle(Theme.ink3)
        }
    }

    // MARK: Other exams: ranked bars

    private func rankedList(_ rows: [BoardPrep.Row]) -> some View {
        let maxMinutes = max(rows.first?.minutes ?? 1, 1)
        return VStack(spacing: 10) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { i, r in
                HStack(spacing: 10) {
                    SpeciesThumb(species: r.species, size: 30)
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(r.name).font(.system(size: 14)).foregroundStyle(Theme.ink).lineLimit(1)
                            Spacer()
                            Text(formatMinutes(r.minutes)).font(.system(size: 13, weight: .medium))
                                .monospacedDigit().foregroundStyle(Theme.ink2)
                        }
                        GeometryReader { geo in
                            Capsule()
                                .fill(i == 0 ? StatsColors.grown : StatsColors.grown.opacity(0.55))
                                .frame(width: max(6, geo.size.width * CGFloat(r.minutes) / CGFloat(maxMinutes) * (grown ? 1 : 0.02)))
                                .animation(.timingCurve(0.22, 1, 0.36, 1, duration: 0.9).delay(Double(i) * 0.05), value: grown)
                        }
                        .frame(height: 8)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func activityList(_ activities: [(activity: StudyActivity, minutes: Int)]) -> some View {
        let maxActivity = max(activities.first?.minutes ?? 1, 1)
        return VStack(alignment: .leading, spacing: 8) {
            Text("HOW YOU STUDIED")
                .font(.system(size: 10, weight: .medium)).tracking(1.4).foregroundStyle(Theme.ink3)
            ForEach(activities, id: \.activity) { a in
                HStack(spacing: 10) {
                    Image(systemName: a.activity.icon).font(.system(size: 12)).foregroundStyle(Theme.rose)
                        .frame(width: 18)
                    Text(a.activity.label).font(.system(size: 13)).foregroundStyle(Theme.ink2)
                        .frame(width: 128, alignment: .leading)
                    GeometryReader { geo in
                        Capsule().fill(StatsColors.withered.opacity(0.85))
                            .frame(width: max(6, geo.size.width * CGFloat(a.minutes) / CGFloat(maxActivity) * (grown ? 1 : 0.02)))
                            .animation(.timingCurve(0.22, 1, 0.36, 1, duration: 0.9), value: grown)
                    }
                    .frame(height: 8)
                    Text(formatMinutes(a.minutes)).font(.system(size: 12)).monospacedDigit().foregroundStyle(Theme.ink2)
                        .frame(width: 58, alignment: .trailing)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}
