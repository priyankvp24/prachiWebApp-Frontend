import Foundation
import Observation
import SwiftUI

/// Where a topic stands in her board prep.
enum TopicStatus: Int, CaseIterable {
    case notStarted = 0, reviewed = 1, mastered = 2

    var next: TopicStatus {
        switch self {
        case .notStarted: .reviewed
        case .reviewed: .mastered
        case .mastered: .notStarted
        }
    }

    var label: String {
        switch self {
        case .notStarted: "Not started"
        case .reviewed: "Reviewed"
        case .mastered: "Mastered"
        }
    }

    var icon: String {
        switch self {
        case .notStarted: "circle"
        case .reviewed: "circle.lefthalf.filled"
        case .mastered: "checkmark.circle.fill"
        }
    }
}

/// What kind of studying a session was.
enum StudyActivity: String, Codable, CaseIterable, Identifiable {
    case review, questions, flashcards, cases
    var id: String { rawValue }

    var label: String {
        switch self {
        case .review: "Content review"
        case .questions: "Practice questions"
        case .flashcards: "Flashcards"
        case .cases: "Case studies"
        }
    }

    var short: String {
        switch self {
        case .review: "Review"
        case .questions: "Questions"
        case .flashcards: "Flashcards"
        case .cases: "Cases"
        }
    }

    var icon: String {
        switch self {
        case .review: "book"
        case .questions: "checklist"
        case .flashcards: "rectangle.on.rectangle"
        case .cases: "person.text.rectangle"
        }
    }
}

/// NBEO exams. Part I ABS follows NBEO's official content matrix (the 17
/// condition areas, see NBEOBlueprint). The other exams use starter lists —
/// sensible groupings, not NBEO's official outlines — until their outlines
/// are added; every subject can be renamed, removed or added.
enum ExamPreset: String, Codable, CaseIterable, Identifiable {
    case partI, partII, tmod, partIII, custom
    var id: String { rawValue }

    var title: String {
        switch self {
        case .partI: "Part I · ABS"
        case .partII: "Part II · PAM"
        case .tmod: "TMOD"
        case .partIII: "Part III · PEPS"
        case .custom: "My own exam"
        }
    }

    /// True when the subjects come from NBEO's published content outline.
    var isOfficial: Bool { self == .partI }

    var fullName: String {
        switch self {
        case .partI: "Applied Basic Science"
        case .partII: "Patient Assessment and Management"
        case .tmod: "Treatment and Management of Ocular Disease"
        case .partIII: "Patient Encounters and Performance Skills"
        case .custom: "Subjects of your choosing"
        }
    }

    var starterSubjects: [String] {
        switch self {
        case .partI:
            NBEOBlueprint.partI.map(\.name)
        case .partII:
            [
                "Anterior Segment & Cornea", "Posterior Segment & Retina", "Glaucoma", "Neuro-ophthalmology",
                "Systemic Disease", "Pharmacology & Therapeutics", "Contact Lenses", "Refraction & Low Vision",
                "Binocular Vision & Pediatrics", "Law, Ethics & Public Health",
            ]
        case .tmod:
            [
                "Ocular Pharmacology", "Anterior Segment Treatment", "Posterior Segment Treatment",
                "Glaucoma Management", "Emergencies & Trauma", "Systemic Medications",
            ]
        case .partIII:
            ["Clinical Skills Practice", "Patient Encounters", "Case Work-ups"]
        case .custom:
            ["Subject 1"]
        }
    }
}

struct StudySubject: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    /// Weekly goal in minutes; 0 means no goal.
    var weeklyGoal: Int
    /// The tree this subject grows.
    var species: TreeSpecies
}

extension StudySubject {
    private enum CodingKeys: String, CodingKey { case id, name, weeklyGoal, species }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        weeklyGoal = (try? c.decode(Int.self, forKey: .weeklyGoal)) ?? 0
        species = (try? c.decode(TreeSpecies.self, forKey: .species)) ?? .oak
    }
}

/// The subject a session is tagged with. Stored on each tree so history keeps
/// its label even if the subject is later renamed or removed.
struct StudyTag: Codable, Equatable {
    var subjectID: String
    var subject: String
    var exam: String
    var species: String?
}

extension StudySubject {
    /// The NBEO content-matrix row this subject is, for Part I subjects.
    var nbeo: NBEOCondition? { NBEOBlueprint.condition(forSubjectID: id) }
}

@Observable
final class StudyPlan {
    var exam: ExamPreset = .partI { didSet { save() } }
    var examDate: Date? { didSet { save() } }
    var subjects: [StudySubject] = [] { didSet { save() } }
    /// NBEO outline checklist: topic id → TopicStatus raw value.
    var topicStatus: [String: Int] = [:] { didSet { save() } }

    private struct Stored: Codable {
        var exam: ExamPreset
        var examDate: Date?
        var subjects: [StudySubject]
        var topics: [String: Int]?
    }

    private static var url: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("studyplan.json")
    }

    init() {
        if let data = try? Data(contentsOf: Self.url),
           let s = try? JSONDecoder().decode(Stored.self, from: data) {
            exam = s.exam
            examDate = s.examDate
            subjects = s.subjects
            topicStatus = s.topics ?? [:]
        } else {
            subjects = Self.starter(for: .partI)
        }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(
            Stored(exam: exam, examDate: examDate, subjects: subjects, topics: topicStatus)
        ) else { return }
        try? data.write(to: Self.url, options: [.atomic])
    }

    // MARK: Editing

    /// Stable ids, so switching back to an exam reconnects its history.
    static func slug(_ exam: ExamPreset, _ name: String) -> String {
        let cleaned = name.lowercased().map { $0.isLetter || $0.isNumber ? $0 : "-" }
        return exam.rawValue + "-" + String(cleaned).split(separator: "-").joined(separator: "-")
    }

    static func starter(for exam: ExamPreset) -> [StudySubject] {
        if exam == .partI {
            return NBEOBlueprint.partI.enumerated().map { i, c in
                StudySubject(id: NBEOBlueprint.subjectID(c), name: c.name, weeklyGoal: 0,
                             species: TreeSpecies.subjectOrder[i % TreeSpecies.subjectOrder.count])
            }
        }
        return exam.starterSubjects.enumerated().map { i, name in
            StudySubject(id: slug(exam, name), name: name, weeklyGoal: 0,
                         species: TreeSpecies.subjectOrder[i % TreeSpecies.subjectOrder.count])
        }
    }

    func switchExam(to newExam: ExamPreset, replaceSubjects: Bool) {
        exam = newExam
        if replaceSubjects { subjects = Self.starter(for: newExam) }
    }

    func resetSubjects() { subjects = Self.starter(for: exam) }

    func addSubject(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var id = Self.slug(exam, trimmed)
        if subjects.contains(where: { $0.id == id }) { id += "-" + String(UUID().uuidString.prefix(4)).lowercased() }
        let used = Set(subjects.map(\.species))
        let species = TreeSpecies.subjectOrder.first { !used.contains($0) }
            ?? TreeSpecies.subjectOrder[subjects.count % TreeSpecies.subjectOrder.count]
        subjects.append(StudySubject(id: id, name: trimmed, weeklyGoal: 0, species: species))
    }

    func rename(_ id: String, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let i = subjects.firstIndex(where: { $0.id == id }) else { return }
        subjects[i].name = trimmed
    }

    func setGoal(_ id: String, minutes: Int) {
        guard let i = subjects.firstIndex(where: { $0.id == id }) else { return }
        subjects[i].weeklyGoal = max(0, minutes)
    }

    func setSpecies(_ id: String, _ species: TreeSpecies) {
        guard let i = subjects.firstIndex(where: { $0.id == id }) else { return }
        subjects[i].species = species
    }

    /// Splits a weekly total across subjects. Part I uses NBEO's item weights
    /// (midpoint of each condition area's range); other exams split evenly.
    /// Goals are rounded to 15 minutes.
    func distributeGoals(totalMinutes: Int) {
        guard !subjects.isEmpty else { return }
        let weights: [Double] = subjects.map { $0.nbeo?.midpointItems ?? 0 }
        let sum = weights.reduce(0, +)
        subjects = subjects.enumerated().map { i, s in
            var s = s
            let share = sum > 0 ? weights[i] / sum : 1 / Double(subjects.count)
            s.weeklyGoal = Int((Double(totalMinutes) * share / 15).rounded()) * 15
            return s
        }
    }

    func remove(at offsets: IndexSet) { subjects.remove(atOffsets: offsets) }
    func move(from source: IndexSet, to destination: Int) { subjects.move(fromOffsets: source, toOffset: destination) }

    func tag(for subject: StudySubject) -> StudyTag {
        StudyTag(subjectID: subject.id, subject: subject.name, exam: exam.title, species: subject.species.rawValue)
    }

    /// Current display name for a tree's subject (follows renames).
    func name(for tree: Tree) -> String? {
        guard let id = tree.subjectID else { return tree.subject }
        return subjects.first(where: { $0.id == id })?.name ?? tree.subject
    }

    // MARK: Topic checklist

    func status(_ topicID: String) -> TopicStatus { TopicStatus(rawValue: topicStatus[topicID] ?? 0) ?? .notStarted }

    func setStatus(_ topicID: String, _ status: TopicStatus) {
        topicStatus[topicID] = status == .notStarted ? nil : status.rawValue
    }

    func cycle(_ topicID: String) { setStatus(topicID, status(topicID).next) }

    struct TopicProgress {
        var reviewed = 0, mastered = 0, total = 0
        var done: Int { reviewed + mastered }
        var fraction: Double { total == 0 ? 0 : Double(done) / Double(total) }
    }

    func topicProgress(conditionID: String) -> TopicProgress {
        var p = TopicProgress()
        for section in NBEOOutline.partI[conditionID] ?? [] {
            for t in section.topics { add(t.id, to: &p) }
        }
        return p
    }

    var overallTopicProgress: TopicProgress {
        var p = TopicProgress()
        for sections in NBEOOutline.partI.values {
            for section in sections { for t in section.topics { add(t.id, to: &p) } }
        }
        return p
    }

    private func add(_ id: String, to p: inout TopicProgress) {
        p.total += 1
        switch status(id) {
        case .reviewed: p.reviewed += 1
        case .mastered: p.mastered += 1
        case .notStarted: break
        }
    }

    // MARK: Progress

    var daysToExam: Int? {
        guard let examDate else { return nil }
        let cal = NYC.calendar
        return cal.dateComponents([.day], from: cal.startOfDay(for: Date()), to: cal.startOfDay(for: examDate)).day
    }

    var weeklyGoalTotal: Int { subjects.reduce(0) { $0 + $1.weeklyGoal } }

    /// Monday 00:00 (New York) of the current week.
    static func weekStart(_ now: Date = Date()) -> Date {
        var cal = NYC.calendar
        cal.firstWeekday = 2
        return cal.dateInterval(of: .weekOfYear, for: now)?.start ?? cal.startOfDay(for: now)
    }

    /// Minutes studied per subject id since `start` (grown and withered both count as study time).
    static func minutesBySubject(_ trees: [Tree], since start: Date) -> [String: Int] {
        var out: [String: Int] = [:]
        for t in trees where t.date >= start {
            guard let id = t.subjectID else { continue }
            out[id, default: 0] += t.minutes
        }
        return out
    }

    /// When each subject was last studied.
    static func lastStudied(_ trees: [Tree]) -> [String: Date] {
        var out: [String: Date] = [:]
        for t in trees {
            guard let id = t.subjectID else { continue }
            if let d = out[id], d >= t.date { continue }
            out[id] = t.date
        }
        return out
    }
}
