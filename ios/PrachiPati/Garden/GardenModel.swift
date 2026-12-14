import Foundation
import Observation
import UIKit
import UserNotifications

/// One tree in the forest. `id` is the millisecond timestamp when it was
/// planted (or died) — the same shape the website stores in localStorage,
/// so forests can be moved between them as JSON.
struct Tree: Codable, Identifiable, Hashable {
    var id: Int64
    var minutes: Int
    var dead: Bool?
    // Board-prep tags (absent on trees grown on the website or untagged sessions)
    var subjectID: String?
    var subject: String?
    var exam: String?
    var activity: String?
    var species: String?
    var discipline: String?
    /// True when she logged the session by hand instead of timing it.
    var manual: Bool?

    var isDead: Bool { dead ?? false }
    var treeSpecies: TreeSpecies { species.flatMap(TreeSpecies.init(rawValue:)) ?? .oak }
    var nbeoDiscipline: NBEODiscipline? { discipline.flatMap(NBEODiscipline.init(rawValue:)) }
    var isManual: Bool { manual ?? false }
    var date: Date { Date(timeIntervalSince1970: Double(id) / 1000) }
    var studyActivity: StudyActivity? { activity.flatMap(StudyActivity.init(rawValue:)) }

    static func now(minutes: Int, dead: Bool = false, tag: StudyTag? = nil, activity: StudyActivity? = nil,
                    discipline: NBEODiscipline? = nil) -> Tree {
        Tree(
            id: Int64(Date().timeIntervalSince1970 * 1000), minutes: minutes, dead: dead ? true : nil,
            subjectID: tag?.subjectID, subject: tag?.subject, exam: tag?.exam, activity: activity?.rawValue,
            species: tag?.species, discipline: tag == nil ? nil : discipline?.rawValue
        )
    }
}

enum GardenPhase: String, Codable { case setup, growing, complete, dead }

enum TimeFilter: String, CaseIterable, Identifiable {
    case week, twoWeeks, month, sixMonths, year, all
    var id: String { rawValue }

    var label: String {
        switch self {
        case .week: "Week"
        case .twoWeeks: "2 Weeks"
        case .month: "Month"
        case .sixMonths: "6 Months"
        case .year: "Year"
        case .all: "All Time"
        }
    }

    var days: Double? {
        switch self {
        case .week: 7
        case .twoWeeks: 14
        case .month: 30
        case .sixMonths: 180
        case .year: 365
        case .all: nil
        }
    }
}

@Observable
final class GardenModel {
    static let minMinutes = 5, maxMinutes = 120, step = 5
    /// How long you may leave the app (without locking the phone) before the tree withers.
    static let graceSeconds: TimeInterval = 5

    static let quotes = [
        "Put down your phone. Let it grow.",
        "Every quiet minute is a new leaf.",
        "Stay with it — roots take time.",
        "Slow and steady grows the forest.",
        "You are doing beautifully. Keep going.",
    ]

    // MARK: State

    var phase: GardenPhase = .setup
    var selectedMinutes: Int = 25 {
        didSet { UserDefaults.standard.set(selectedMinutes, forKey: Keys.lastMinutes) }
    }
    private(set) var forest: [Tree] = []
    var quoteIndex = 0
    var confirmGiveUp = false

    /// What she's studying this session (NBEO subject + kind of study).
    var studyTag: StudyTag? {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(studyTag), forKey: Keys.studyTag) }
    }
    var activity: StudyActivity? {
        didSet { UserDefaults.standard.set(activity?.rawValue, forKey: Keys.activity) }
    }
    /// NBEO discipline for this session (Part I: Anatomy, Optics, …).
    var discipline: NBEODiscipline? {
        didSet { UserDefaults.standard.set(discipline?.rawValue, forKey: Keys.discipline) }
    }
    /// The kind of tree this session grows (each subject has its own).
    var currentSpecies: TreeSpecies { studyTag?.species.flatMap(TreeSpecies.init(rawValue:)) ?? .oak }

    /// Session bookkeeping (wall-clock based so it survives backgrounding).
    private(set) var endAt: Date?
    private(set) var totalSeconds: Int = 0
    private(set) var remaining: Int = 0
    /// Elapsed seconds at the moment a tree died.
    private(set) var diedAfter: Int = 0

    @ObservationIgnored private var ticker: Timer?
    @ObservationIgnored private var quoteTimer: Timer?
    @ObservationIgnored private var confirmTask: Task<Void, Never>?
    @ObservationIgnored private var leftAt: Date?
    @ObservationIgnored private var backgroundTask: UIBackgroundTaskIdentifier = .invalid

    private enum Keys {
        static let forest = "garden_forest"
        static let lastMinutes = "garden_last_minutes"
        static let session = "garden_active_session"
        static let studyTag = "garden_study_tag"
        static let activity = "garden_study_activity"
        static let discipline = "garden_study_discipline"
    }

    private struct ActiveSession: Codable { var endAt: Date; var totalSeconds: Int }

    init() {
        let saved = UserDefaults.standard.integer(forKey: Keys.lastMinutes)
        selectedMinutes = (Self.minMinutes...Self.maxMinutes).contains(saved) ? saved : 25
        forest = Self.loadForest()
        if let data = UserDefaults.standard.data(forKey: Keys.studyTag) {
            studyTag = try? JSONDecoder().decode(StudyTag.self, from: data)
        }
        activity = UserDefaults.standard.string(forKey: Keys.activity).flatMap(StudyActivity.init(rawValue:))
        discipline = UserDefaults.standard.string(forKey: Keys.discipline).flatMap(NBEODiscipline.init(rawValue:))
        restoreSession()
        _ = LockObserver.shared
    }

    // MARK: Derived

    var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return Double(totalSeconds - remaining) / Double(totalSeconds)
    }

    var sessionMinutes: Int { totalSeconds > 0 ? Int((Double(totalSeconds) / 60).rounded()) : selectedMinutes }

    var ringFraction: Double {
        switch phase {
        case .setup: Double(selectedMinutes) / Double(Self.maxMinutes)
        case .complete: 1
        case .growing, .dead: progress
        }
    }

    var clockSeconds: Int {
        switch phase {
        case .setup: selectedMinutes * 60
        case .growing: remaining
        case .complete: sessionMinutes * 60
        case .dead: diedAfter
        }
    }

    var liveCount: Int { forest.filter { !$0.isDead }.count }
    var totalMinutes: Int { forest.reduce(0) { $0 + $1.minutes } }

    func trees(in filter: TimeFilter) -> [Tree] {
        guard let days = filter.days else { return forest }
        let cutoff = Int64((Date().timeIntervalSince1970 - days * 86_400) * 1000)
        return forest.filter { $0.id >= cutoff }
    }

    // MARK: Setup dial

    func setMinutes(_ m: Int) {
        let next = max(Self.minMinutes, min(Self.maxMinutes, m))
        guard next != selectedMinutes else { return }
        selectedMinutes = next
        Haptics.tick()
    }

    // MARK: Session lifecycle

    func start() {
        guard phase == .setup || phase == .complete || phase == .dead, selectedMinutes >= Self.minMinutes else { return }
        totalSeconds = selectedMinutes * 60
        endAt = Date().addingTimeInterval(TimeInterval(totalSeconds))
        remaining = totalSeconds
        quoteIndex = Int.random(in: 0..<Self.quotes.count)
        confirmGiveUp = false
        phase = .growing
        saveSession()
        startTimers()
        Haptics.tap()
        Notifications.requestAuthorizationIfNeeded()
        if let endAt { Notifications.scheduleGrown(at: endAt, minutes: selectedMinutes) }
    }

    func giveUpTapped() {
        guard phase == .growing else { return }
        if confirmGiveUp {
            confirmGiveUp = false
            kill(elapsed: totalSeconds - remaining)
        } else {
            confirmGiveUp = true
            Haptics.warning()
            confirmTask?.cancel()
            confirmTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(3.2))
                if !Task.isCancelled { self?.confirmGiveUp = false }
            }
        }
    }

    func reset() {
        totalSeconds = 0
        remaining = 0
        endAt = nil
        phase = .setup
    }

    private func tick() {
        guard phase == .growing, let endAt else { return }
        remaining = max(0, Int(ceil(endAt.timeIntervalSinceNow)))
        if remaining == 0 { complete() }
    }

    private func complete() {
        let minutes = sessionMinutes
        let ordinal = forest.filter { !$0.isDead && $0.date >= NYC.startOfToday() }.count + 1
        append(Tree.now(minutes: minutes, tag: studyTag, activity: activity, discipline: discipline))
        API.notify("tree-planted", minutes: minutes, ordinal: ordinal, subject: studyTag?.subject)
        finishSession(as: .complete)
        Haptics.success()
    }

    private func kill(elapsed: Int) {
        diedAfter = max(0, elapsed)
        let minutes = Int((Double(diedAfter) / 60).rounded())
        let ordinal = forest.filter { $0.isDead && $0.date >= NYC.startOfToday() }.count + 1
        append(Tree.now(minutes: minutes, dead: true, tag: studyTag, activity: activity, discipline: discipline))
        API.notify("tree-died", minutes: minutes, ordinal: ordinal, subject: studyTag?.subject)
        Notifications.cancelGrown()
        finishSession(as: .dead)
        Haptics.error()
    }

    private func finishSession(as phase: GardenPhase) {
        stopTimers()
        endAt = nil
        clearSession()
        self.phase = phase
    }

    private func startTimers() {
        stopTimers()
        let t = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)
        ticker = t
        let q = Timer(timeInterval: 18, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.quoteIndex = (self.quoteIndex + 1) % Self.quotes.count
        }
        RunLoop.main.add(q, forMode: .common)
        quoteTimer = q
    }

    private func stopTimers() {
        ticker?.invalidate(); ticker = nil
        quoteTimer?.invalidate(); quoteTimer = nil
    }

    // MARK: Leaving the app
    //
    // The tree only dies if she LEAVES the app (home screen, another app).
    // The phone going to sleep or being locked is always fine: when she unlocks,
    // she's right back in the Garden with the tree still growing.
    // Switching apps by accident gets a 5-second grace period and a nudge.

    func didEnterBackground() {
        guard phase == .growing else { return }
        let left = Date()
        leftAt = left
        // Stay awake briefly so both lock signals can arrive (iOS allows ~30 s).
        endBackgroundTask()
        let task = UIApplication.shared.beginBackgroundTask { [weak self] in self?.endBackgroundTask() }
        backgroundTask = task

        // Nudge only if this doesn't look like the phone going to sleep. Sent after
        // 1 s: long enough for the lock signal to arrive, early enough to act on.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            guard let self, self.phase == .growing, self.leftAt == left else { return }
            if !LockObserver.shared.lockedWhenLeaving(left) {
                Notifications.warnLeaving(grace: Int(Self.graceSeconds))
            }
        }
        // If the backup lock signal shows it was a lock after all, take the nudge back.
        DispatchQueue.main.asyncAfter(deadline: .now() + 17) { [weak self] in
            guard let self else { return }
            if LockObserver.shared.lockedWhenLeaving(left) { Notifications.cancelWarning() }
            if self.backgroundTask == task { self.endBackgroundTask() }
        }
    }

    func didBecomeActive() {
        Notifications.cancelWarning()
        guard phase == .growing else { leftAt = nil; return }
        guard let left = leftAt else { tick(); return }
        leftAt = nil

        let deadline = left.addingTimeInterval(Self.graceSeconds)
        let wasLocked = LockObserver.shared.lockedWhenLeaving(left)
        if wasLocked || Date() <= deadline {
            tick()
        } else if let endAt, endAt <= deadline {
            // The session finished before the grace period ran out.
            tick()
        } else {
            let elapsed = Int(deadline.timeIntervalSince(endAt?.addingTimeInterval(-TimeInterval(totalSeconds)) ?? left))
            kill(elapsed: min(totalSeconds, elapsed))
        }
    }

    private func endBackgroundTask() {
        guard backgroundTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundTask)
        backgroundTask = .invalid
    }

    // MARK: Persistence

    private func append(_ tree: Tree) {
        forest.append(tree)
        Self.saveForest(forest)
    }

    private static var forestURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("forest.json")
    }

    private static func loadForest() -> [Tree] {
        guard let data = try? Data(contentsOf: forestURL) else { return [] }
        return (try? JSONDecoder().decode([Tree].self, from: data)) ?? []
    }

    private static func saveForest(_ forest: [Tree]) {
        guard let data = try? JSONEncoder().encode(forest) else { return }
        try? data.write(to: forestURL, options: [.atomic])
    }

    /// Adds trees exported from the website (`localStorage.garden_forest`), skipping duplicates.
    @discardableResult
    func importForest(json: String) -> Int {
        guard let data = json.data(using: .utf8),
              let trees = try? JSONDecoder().decode([Tree].self, from: data) else { return -1 }
        let known = Set(forest.map(\.id))
        let fresh = trees.filter { !known.contains($0.id) }
        forest = (forest + fresh).sorted { $0.id < $1.id }
        Self.saveForest(forest)
        return fresh.count
    }

    /// Adds a session she studied without the timer. `end` is when it finished.
    /// Manual sessions don't send the backend's planted/died notifications.
    func logSession(end: Date, minutes: Int, tag: StudyTag?, activity: StudyActivity?,
                    discipline: NBEODiscipline?, withered: Bool = false) {
        var id = Int64(end.timeIntervalSince1970 * 1000)
        let used = Set(forest.map(\.id))
        while used.contains(id) { id += 1 }
        let tree = Tree(
            id: id, minutes: max(1, minutes), dead: withered ? true : nil,
            subjectID: tag?.subjectID, subject: tag?.subject, exam: tag?.exam, activity: activity?.rawValue,
            species: tag?.species, discipline: tag == nil ? nil : discipline?.rawValue, manual: true
        )
        forest = (forest + [tree]).sorted { $0.id < $1.id }
        Self.saveForest(forest)
        Haptics.success()
    }

    func deleteTree(_ id: Int64) {
        forest.removeAll { $0.id == id }
        Self.saveForest(forest)
    }

    /// Deletes every tree on this phone. The study plan is kept.
    func clearAllTrees() {
        forest = []
        Self.saveForest(forest)
        if phase != .growing { reset() }
    }

    func exportForestJSON() -> String {
        guard let data = try? JSONEncoder().encode(forest) else { return "[]" }
        return String(decoding: data, as: UTF8.self)
    }

    private func saveSession() {
        guard let endAt, let data = try? JSONEncoder().encode(ActiveSession(endAt: endAt, totalSeconds: totalSeconds)) else { return }
        UserDefaults.standard.set(data, forKey: Keys.session)
    }

    private func clearSession() { UserDefaults.standard.removeObject(forKey: Keys.session) }

    /// If iOS closed the app mid-session (usually while the phone was locked),
    /// pick the session back up — or plant the tree if its time already ran out.
    private func restoreSession() {
        guard let data = UserDefaults.standard.data(forKey: Keys.session),
              let s = try? JSONDecoder().decode(ActiveSession.self, from: data) else { return }
        totalSeconds = s.totalSeconds
        endAt = s.endAt
        remaining = max(0, Int(ceil(s.endAt.timeIntervalSinceNow)))
        phase = .growing
        if remaining == 0 { complete() } else { startTimers() }
    }
}

// MARK: - Screen lock detection

/// Tells "the phone went to sleep / was locked" apart from "she left the app".
///
/// Two independent signals, so a sleeping phone is never mistaken for leaving:
/// 1. iOS's "lock complete" signal, which fires the instant the screen locks —
///    whether she presses the side button or the phone auto-locks.
/// 2. Protected data becoming unavailable, which iOS announces about 10 seconds
///    after a passcode-protected phone locks. This is the backup if (1) is missed.
///
/// Only a lock that happens *as the Garden leaves the screen* counts. A lock
/// that happens later, after she has already switched to another app, doesn't.
final class LockObserver {
    static let shared = LockObserver()
    private(set) var lastLockComplete: Date?
    private(set) var lastProtectedDataLoss: Date?

    private init() {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        let observer = Unmanaged.passUnretained(self).toOpaque()
        CFNotificationCenterAddObserver(
            center, observer,
            { _, observer, _, _, _ in
                guard let observer else { return }
                let me = Unmanaged<LockObserver>.fromOpaque(observer).takeUnretainedValue()
                let now = Date()
                DispatchQueue.main.async { me.lastLockComplete = now }
            },
            "com.apple.springboard.lockcomplete" as CFString,
            nil,
            .deliverImmediately
        )
        NotificationCenter.default.addObserver(
            forName: UIApplication.protectedDataWillBecomeUnavailableNotification,
            object: nil, queue: .main
        ) { [weak self] _ in
            self?.lastProtectedDataLoss = Date()
        }
    }

    /// Was the screen locked at (about) the moment the app left the screen?
    func lockedWhenLeaving(_ left: Date) -> Bool {
        if let t = lastLockComplete,
           t >= left.addingTimeInterval(-3), t <= left.addingTimeInterval(4) {
            return true
        }
        // Protected data goes away ~10 s after the lock itself.
        if let t = lastProtectedDataLoss,
           t >= left.addingTimeInterval(5), t <= left.addingTimeInterval(16) {
            return true
        }
        return false
    }
}

// MARK: - Local notifications

enum Notifications {
    private static let grownID = "garden.grown"
    private static let warnID = "garden.warn"

    static func requestAuthorizationIfNeeded() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func scheduleGrown(at date: Date, minutes: Int) {
        let content = UNMutableNotificationContent()
        content.title = "Your oak is fully grown 🌳"
        content.body = "\(minutes) minutes of quiet focus. It’s been planted in your forest."
        content.sound = .default
        let interval = max(1, date.timeIntervalSinceNow)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: grownID, content: content, trigger: trigger))
    }

    static func cancelGrown() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [grownID])
    }

    static func warnLeaving(grace: Int) {
        let content = UNMutableNotificationContent()
        content.title = "Your tree is still growing 🌱"
        content.body = "Come back now — it withers in \(grace) seconds."
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: warnID, content: content, trigger: nil))
    }

    static func cancelWarning() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [warnID])
        center.removeDeliveredNotifications(withIdentifiers: [warnID])
    }

    // MARK: Come-back reminders

    /// Settings key; reminders are on unless she turns them off in More.
    static let nudgesEnabledKey = "nudges_enabled"
    private static let nudgeCount = 15 // 8-hour steps → 5 days
    private static let nudgeIDs = (0..<20).map { "garden.nudge.\($0)" }

    static var nudgesEnabled: Bool {
        UserDefaults.standard.object(forKey: nudgesEnabledKey) as? Bool ?? true
    }

    static func cancelNudges() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: nudgeIDs)
        center.removeDeliveredNotifications(withIdentifiers: nudgeIDs)
    }

    /// Schedules a reminder for every 8 hours she stays away, starting now.
    /// Ones that would land between 10 PM and 8 AM move to 8:30 AM.
    static func scheduleNudges(forest: [Tree], plan: StudyPlan, now: Date = Date()) {
        cancelNudges()
        guard nudgesEnabled else { return }

        let messages = nudgeMessages(forest: forest, plan: plan, now: now)
        let cal = Calendar.current
        var step = now
        var last: Date?
        var index = 0

        for _ in 0..<nudgeCount {
            step = step.addingTimeInterval(8 * 3600)
            var when = step
            let hour = cal.component(.hour, from: when)
            if hour >= 22 || hour < 8 {
                var morning = cal.date(bySettingHour: 8, minute: 30, second: 0, of: when) ?? when
                if morning < when { morning = cal.date(byAdding: .day, value: 1, to: morning) ?? morning }
                when = morning
            }
            // Two steps can move to the same morning: keep only one.
            if let last, when.timeIntervalSince(last) < 3 * 3600 { continue }
            last = when

            let message = messages[index % messages.count]
            let content = UNMutableNotificationContent()
            content.title = message.title
            content.body = message.body
            content.sound = .default
            let parts = cal.dateComponents([.year, .month, .day, .hour, .minute], from: when)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            UNUserNotificationCenter.current().add(
                UNNotificationRequest(identifier: nudgeIDs[index], content: content, trigger: trigger)
            )
            index += 1
        }
    }

    private static func nudgeMessages(forest: [Tree], plan: StudyPlan, now: Date) -> [(title: String, body: String)] {
        var out: [(title: String, body: String)] = [
            ("Your garden misses you 🌱", "It’s been a while. One 25-minute tree is all it takes to get going again."),
        ]
        if let days = plan.daysToExam, days > 0 {
            out.append(("NBEO \(plan.exam.title) · \(days) day\(days == 1 ? "" : "s") to go",
                        "A focused tree today is a step closer. Pick an area and plant one."))
        }
        let streak = FocusStats.compute(trees: forest, period: .week, now: now).currentStreak
        if streak > 0 {
            out.append(("Keep your \(streak)-day streak 🔥", "Today’s tree is still waiting to be planted."))
        }
        let last = StudyPlan.lastStudied(forest)
        if let neglected = plan.subjects
            .filter({ $0.nbeo != nil })
            .min(by: { (last[$0.id] ?? .distantPast) < (last[$1.id] ?? .distantPast) }) {
            out.append(("\(neglected.name) is waiting",
                        "It hasn’t had a tree in a while. Grow a \(neglected.species.name.lowercased()) for it today?"))
        }
        let progress = plan.overallTopicProgress
        if plan.exam.isOfficial, progress.total > 0, progress.done < progress.total {
            out.append(("\(progress.total - progress.done) topics to go",
                        "Tick one more off the NBEO checklist with a short session."))
        }
        return out
    }
}
