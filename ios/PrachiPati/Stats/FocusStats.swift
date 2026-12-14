import Foundation

/// The period the whole Stats screen is scoped to.
enum StatsPeriod: String, CaseIterable, Identifiable {
    case week, month, year, all
    var id: String { rawValue }

    var label: String {
        switch self {
        case .week: "7 days"
        case .month: "30 days"
        case .year: "12 months"
        case .all: "All time"
        }
    }

    var comparison: String? {
        switch self {
        case .week: "previous 7 days"
        case .month: "previous 30 days"
        case .year: "previous 12 months"
        case .all: nil
        }
    }
}

/// One column of the "focus over time" chart (a day or a month).
struct StatsBucket: Identifiable {
    let key: String
    let label: String
    let longLabel: String
    let start: Date
    let end: Date
    var grownMinutes = 0
    var witheredMinutes = 0
    var grown = 0
    var withered = 0

    var id: String { key }
    var totalMinutes: Int { grownMinutes + witheredMinutes }
}

struct HourStat: Identifiable { let hour: Int; let minutes: Double; var id: Int { hour } }
struct WeekdayStat: Identifiable { let index: Int; let short: String; let name: String; let average: Double; let total: Int; var id: Int { index } }
struct LengthStat: Identifiable { let label: String; let count: Int; var id: String { label } }
struct WeekCompletion: Identifiable { let start: Date; let label: String; let grown: Int; let withered: Int
    var id: Date { start }
    var sessions: Int { grown + withered }
    var rate: Double? { sessions == 0 ? nil : Double(grown) / Double(sessions) }
}
struct HeatCell: Identifiable { let date: Date; let minutes: Int; let future: Bool; var id: Date { date } }

struct Records {
    var longestSession: (minutes: Int, date: Date)?
    var bestDay: (minutes: Int, date: Date)?
    var mostTreesInDay: (count: Int, date: Date)?
    var totalMinutes = 0
    var totalGrown = 0
    var totalWithered = 0
    var firstSession: Date?
}

/// Everything the Stats screen shows, computed from the saved forest.
/// Days, weeks and hours are bucketed in New York time, like the website.
struct FocusStats {
    let period: StatsPeriod
    let buckets: [StatsBucket]
    /// Trees inside the selected period, oldest first.
    let periodTrees: [Tree]
    let totalMinutes: Int
    let previousMinutes: Int?
    let grown: Int
    let withered: Int
    let grownMinutes: Int
    let witheredMinutes: Int
    let averageSession: Int?
    let longestSession: Int?
    let averageGiveUp: Int?
    let focusDays: Int
    let daysInPeriod: Int
    let byHour: [HourStat]
    let byWeekday: [WeekdayStat]
    let lengths: [LengthStat]
    let weeklyCompletion: [WeekCompletion]
    let heatmap: [[HeatCell]]
    let currentStreak: Int
    let bestStreak: Int
    let records: Records

    var sessions: Int { grown + withered }
    var completionRate: Double? { sessions == 0 ? nil : Double(grown) / Double(sessions) }
    var averagePerFocusDay: Int? { focusDays == 0 ? nil : totalMinutes / focusDays }
    var averageBucketMinutes: Double {
        buckets.isEmpty ? 0 : Double(buckets.reduce(0) { $0 + $1.totalMinutes }) / Double(buckets.count)
    }
    var peakHour: HourStat? { byHour.max { $0.minutes < $1.minutes }.flatMap { $0.minutes > 0 ? $0 : nil } }
    var bestWeekday: WeekdayStat? { byWeekday.max { $0.average < $1.average }.flatMap { $0.average > 0 ? $0 : nil } }

    // MARK: - Computation

    static var calendar: Calendar {
        var cal = NYC.calendar
        cal.firstWeekday = 2 // Monday
        return cal
    }

    private static func formatter(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.timeZone = NYC.timeZone
        f.locale = Locale(identifier: "en_US")
        f.dateFormat = format
        return f
    }

    static func compute(trees allTrees: [Tree], period: StatsPeriod, now: Date = Date()) -> FocusStats {
        let cal = calendar
        let today = cal.startOfDay(for: now)
        let trees = allTrees.sorted { $0.id < $1.id }

        // Buckets for the selected period
        var buckets = makeBuckets(period: period, trees: trees, today: today, cal: cal)
        let periodStart = period == .all ? Date.distantPast : (buckets.first?.start ?? today)
        let periodEnd = buckets.last?.end ?? cal.date(byAdding: .day, value: 1, to: today)!
        let inPeriod = trees.filter { $0.date >= periodStart && $0.date < periodEnd }

        for tree in inPeriod {
            guard let i = buckets.firstIndex(where: { tree.date >= $0.start && tree.date < $0.end }) else { continue }
            if tree.isDead {
                buckets[i].withered += 1
                buckets[i].witheredMinutes += tree.minutes
            } else {
                buckets[i].grown += 1
                buckets[i].grownMinutes += tree.minutes
            }
        }

        // Previous window, for the headline comparison
        var previous: Int?
        if period != .all, let first = buckets.first {
            let prevStart: Date
            switch period {
            case .week: prevStart = cal.date(byAdding: .day, value: -7, to: first.start)!
            case .month: prevStart = cal.date(byAdding: .day, value: -30, to: first.start)!
            default: prevStart = cal.date(byAdding: .month, value: -12, to: first.start)!
            }
            previous = trees.filter { $0.date >= prevStart && $0.date < first.start }.reduce(0) { $0 + $1.minutes }
        }

        let grownTrees = inPeriod.filter { !$0.isDead }
        let witheredTrees = inPeriod.filter { $0.isDead }
        let grownMinutes = grownTrees.reduce(0) { $0 + $1.minutes }
        let witheredMinutes = witheredTrees.reduce(0) { $0 + $1.minutes }

        // Days covered by the period (for averages)
        let rangeStart: Date = {
            if period == .all { return trees.first.map { cal.startOfDay(for: $0.date) } ?? today }
            return buckets.first?.start ?? today
        }()
        let days = daysBetween(rangeStart, today, cal)
        let focusDays = Set(inPeriod.map { cal.startOfDay(for: $0.date) }).count

        return FocusStats(
            period: period,
            buckets: buckets,
            periodTrees: inPeriod,
            totalMinutes: grownMinutes + witheredMinutes,
            previousMinutes: previous,
            grown: grownTrees.count,
            withered: witheredTrees.count,
            grownMinutes: grownMinutes,
            witheredMinutes: witheredMinutes,
            averageSession: grownTrees.isEmpty ? nil : Int((Double(grownMinutes) / Double(grownTrees.count)).rounded()),
            longestSession: grownTrees.map(\.minutes).max(),
            averageGiveUp: witheredTrees.isEmpty ? nil : Int((Double(witheredMinutes) / Double(witheredTrees.count)).rounded()),
            focusDays: focusDays,
            daysInPeriod: days.count,
            byHour: hourly(inPeriod, cal),
            byWeekday: weekdays(inPeriod, days: days, cal),
            lengths: lengths(grownTrees),
            weeklyCompletion: weeklyCompletion(trees, today: today, cal),
            heatmap: heatmap(trees, today: today, cal),
            currentStreak: currentStreak(trees, today: today, cal),
            bestStreak: bestStreak(trees, cal),
            records: records(trees, cal)
        )
    }

    private static func makeBuckets(period: StatsPeriod, trees: [Tree], today: Date, cal: Calendar) -> [StatsBucket] {
        switch period {
        case .week, .month:
            let n = period == .week ? 7 : 30
            let short = formatter(period == .week ? "EEE" : "d")
            let long = formatter("EEE, MMM d")
            return (0..<n).map { i in
                let start = cal.date(byAdding: .day, value: i - (n - 1), to: today)!
                let end = cal.date(byAdding: .day, value: 1, to: start)!
                return StatsBucket(key: long.string(from: start), label: short.string(from: start),
                                   longLabel: long.string(from: start), start: start, end: end)
            }
        case .year, .all:
            let thisMonth = cal.date(from: cal.dateComponents([.year, .month], from: today))!
            var count = 12
            if period == .all {
                guard let first = trees.first else { return [] }
                let firstMonth = cal.date(from: cal.dateComponents([.year, .month], from: first.date))!
                count = max(1, (cal.dateComponents([.month], from: firstMonth, to: thisMonth).month ?? 0) + 1)
            }
            let short = formatter(period == .all && count > 12 ? "MMM yy" : "MMM")
            let long = formatter("MMMM yyyy")
            return (0..<count).map { i in
                let start = cal.date(byAdding: .month, value: i - (count - 1), to: thisMonth)!
                let end = cal.date(byAdding: .month, value: 1, to: start)!
                return StatsBucket(key: long.string(from: start), label: short.string(from: start),
                                   longLabel: long.string(from: start), start: start, end: end)
            }
        }
    }

    private static func daysBetween(_ start: Date, _ end: Date, _ cal: Calendar) -> [Date] {
        var days: [Date] = []
        var d = cal.startOfDay(for: start)
        while d <= end {
            days.append(d)
            d = cal.date(byAdding: .day, value: 1, to: d)!
        }
        return days
    }

    /// Minutes of focus in each hour of the day. A session is spread across
    /// every hour it actually covered (it ends at the tree's timestamp).
    private static func hourly(_ trees: [Tree], _ cal: Calendar) -> [HourStat] {
        var minutes = Array(repeating: 0.0, count: 24)
        for tree in trees where tree.minutes > 0 {
            let start = tree.date.addingTimeInterval(-Double(tree.minutes) * 60)
            for m in 0..<tree.minutes {
                let t = start.addingTimeInterval(Double(m) * 60 + 30)
                minutes[cal.component(.hour, from: t)] += 1
            }
        }
        return minutes.enumerated().map { HourStat(hour: $0.offset, minutes: $0.element) }
    }

    /// Average minutes on each weekday (Monday first), over the days in the period.
    private static func weekdays(_ trees: [Tree], days: [Date], _ cal: Calendar) -> [WeekdayStat] {
        func index(_ d: Date) -> Int { (cal.component(.weekday, from: d) + 5) % 7 }
        var totals = Array(repeating: 0, count: 7)
        var counts = Array(repeating: 0, count: 7)
        for d in days { counts[index(d)] += 1 }
        for t in trees { totals[index(t.date)] += t.minutes }
        let short = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        let names = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
        return (0..<7).map { i in
            WeekdayStat(index: i, short: short[i], name: names[i],
                        average: counts[i] == 0 ? 0 : Double(totals[i]) / Double(counts[i]), total: totals[i])
        }
    }

    private static func lengths(_ grown: [Tree]) -> [LengthStat] {
        let bands: [(String, ClosedRange<Int>)] = [
            ("<15", 0...14), ("15–29", 15...29), ("30–44", 30...44),
            ("45–59", 45...59), ("60–89", 60...89), ("90+", 90...Int.max),
        ]
        return bands.map { label, range in
            LengthStat(label: label, count: grown.filter { range.contains($0.minutes) }.count)
        }
    }

    private static func weeklyCompletion(_ trees: [Tree], today: Date, _ cal: Calendar) -> [WeekCompletion] {
        let thisWeek = cal.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        let f = formatter("MMM d")
        return (0..<12).map { i in
            let start = cal.date(byAdding: .weekOfYear, value: i - 11, to: thisWeek)!
            let end = cal.date(byAdding: .day, value: 7, to: start)!
            let week = trees.filter { $0.date >= start && $0.date < end }
            return WeekCompletion(start: start, label: f.string(from: start),
                                  grown: week.filter { !$0.isDead }.count, withered: week.filter(\.isDead).count)
        }
    }

    /// 18 weeks of days, one column per week (Monday at the top).
    private static func heatmap(_ trees: [Tree], today: Date, _ cal: Calendar) -> [[HeatCell]] {
        let thisWeek = cal.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        let first = cal.date(byAdding: .weekOfYear, value: -17, to: thisWeek)!
        var perDay: [Date: Int] = [:]
        for t in trees where t.date >= first {
            perDay[cal.startOfDay(for: t.date), default: 0] += t.minutes
        }
        return (0..<18).map { w in
            (0..<7).map { d in
                let day = cal.date(byAdding: .day, value: w * 7 + d, to: first)!
                return HeatCell(date: day, minutes: perDay[day] ?? 0, future: day > today)
            }
        }
    }

    /// Consecutive days (ending today, or yesterday if today has none yet) with a grown tree.
    private static func currentStreak(_ trees: [Tree], today: Date, _ cal: Calendar) -> Int {
        let days = Set(trees.filter { !$0.isDead }.map { cal.startOfDay(for: $0.date) })
        var day = today
        if !days.contains(day) { day = cal.date(byAdding: .day, value: -1, to: day)! }
        var streak = 0
        while days.contains(day) {
            streak += 1
            day = cal.date(byAdding: .day, value: -1, to: day)!
        }
        return streak
    }

    private static func bestStreak(_ trees: [Tree], _ cal: Calendar) -> Int {
        let days = Set(trees.filter { !$0.isDead }.map { cal.startOfDay(for: $0.date) }).sorted()
        var best = 0, run = 0
        var previous: Date?
        for d in days {
            if let p = previous, cal.date(byAdding: .day, value: 1, to: p) == d { run += 1 } else { run = 1 }
            best = max(best, run)
            previous = d
        }
        return best
    }

    private static func records(_ trees: [Tree], _ cal: Calendar) -> Records {
        var r = Records()
        r.totalMinutes = trees.reduce(0) { $0 + $1.minutes }
        r.totalGrown = trees.filter { !$0.isDead }.count
        r.totalWithered = trees.count - r.totalGrown
        r.firstSession = trees.first?.date
        if let longest = trees.filter({ !$0.isDead }).max(by: { $0.minutes < $1.minutes }) {
            r.longestSession = (longest.minutes, longest.date)
        }
        var dayMinutes: [Date: Int] = [:]
        var dayGrown: [Date: Int] = [:]
        for t in trees {
            let d = cal.startOfDay(for: t.date)
            dayMinutes[d, default: 0] += t.minutes
            if !t.isDead { dayGrown[d, default: 0] += 1 }
        }
        if let best = dayMinutes.max(by: { $0.value < $1.value }), best.value > 0 {
            r.bestDay = (best.value, best.key)
        }
        if let most = dayGrown.max(by: { $0.value < $1.value }) {
            r.mostTreesInDay = (most.value, most.key)
        }
        return r
    }
}

/// "2h 05m", "45m", "0m".
func formatMinutes(_ minutes: Int) -> String {
    let h = minutes / 60, m = minutes % 60
    if h == 0 { return "\(m)m" }
    return m == 0 ? "\(h)h" : "\(h)h \(String(format: "%02d", m))m"
}
