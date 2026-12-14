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

    var isDead: Bool { dead ?? false }
    var date: Date { Date(timeIntervalSince1970: Double(id) / 1000) }

    static func now(minutes: Int, dead: Bool = false) -> Tree {
        Tree(id: Int64(Date().timeIntervalSince1970 * 1000), minutes: minutes, dead: dead ? true : nil)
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
    static let graceSeconds: TimeInterval = 10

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
    }

    private struct ActiveSession: Codable { var endAt: Date; var totalSeconds: Int }

    init() {
        let saved = UserDefaults.standard.integer(forKey: Keys.lastMinutes)
        selectedMinutes = (Self.minMinutes...Self.maxMinutes).contains(saved) ? saved : 25
        forest = Self.loadForest()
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
        append(Tree.now(minutes: minutes))
        API.notify("tree-planted", minutes: minutes, ordinal: ordinal)
        finishSession(as: .complete)
        Haptics.success()
    }

    private func kill(elapsed: Int) {
        diedAfter = max(0, elapsed)
        let minutes = Int((Double(diedAfter) / 60).rounded())
        let ordinal = forest.filter { $0.isDead && $0.date >= NYC.startOfToday() }.count + 1
        append(Tree.now(minutes: minutes, dead: true))
        API.notify("tree-died", minutes: minutes, ordinal: ordinal)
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
    // Like the web version, leaving kills the tree — but on a phone, locking the
    // screen is fine. Switching to another app gives a short grace period and a
    // nudge notification.

    func didEnterBackground() {
        guard phase == .growing else { return }
        let left = Date()
        leftAt = left
        backgroundTask = UIApplication.shared.beginBackgroundTask { [weak self] in self?.endBackgroundTask() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self else { return }
            if self.phase == .growing, self.leftAt == left, !LockObserver.shared.locked(since: left) {
                Notifications.warnLeaving(grace: Int(Self.graceSeconds))
            }
            self.endBackgroundTask()
        }
    }

    func didBecomeActive() {
        Notifications.cancelWarning()
        guard phase == .growing else { leftAt = nil; return }
        guard let left = leftAt else { tick(); return }
        leftAt = nil

        let deadline = left.addingTimeInterval(Self.graceSeconds)
        let wasLocked = LockObserver.shared.locked(since: left)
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

/// Listens for the system "lock complete" signal so locking the phone during a
/// session doesn't count as leaving the app.
final class LockObserver {
    static let shared = LockObserver()
    private(set) var lastLock: Date?

    private init() {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        let observer = Unmanaged.passUnretained(self).toOpaque()
        CFNotificationCenterAddObserver(
            center, observer,
            { _, observer, _, _, _ in
                guard let observer else { return }
                let me = Unmanaged<LockObserver>.fromOpaque(observer).takeUnretainedValue()
                DispatchQueue.main.async { me.lastLock = Date() }
            },
            "com.apple.springboard.lockcomplete" as CFString,
            nil,
            .deliverImmediately
        )
    }

    func locked(since date: Date) -> Bool {
        guard let lastLock else { return false }
        return lastLock >= date.addingTimeInterval(-2)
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
        content.body = "Come back within \(grace) seconds or it will wither."
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: warnID, content: content, trigger: nil))
    }

    static func cancelWarning() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [warnID])
        center.removeDeliveredNotifications(withIdentifiers: [warnID])
    }
}
