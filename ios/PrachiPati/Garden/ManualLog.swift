import SwiftUI

/// Log a session studied without the timer (a library block, a class, a review group).
struct ManualLogSheet: View {
    @Environment(GardenModel.self) private var garden
    @Environment(StudyPlan.self) private var plan
    @Environment(\.dismiss) private var dismiss

    @State private var start: Date = {
        // An hour ago, rounded down to 5 minutes
        let t = Date().addingTimeInterval(-3_600).timeIntervalSinceReferenceDate
        return Date(timeIntervalSinceReferenceDate: (t / 300).rounded(.down) * 300)
    }()
    @State private var hours = 1
    @State private var minutes = 0
    @State private var subjectID: String?
    @State private var discipline: NBEODiscipline?
    @State private var activity: StudyActivity?
    @State private var withered = false
    @State private var prefilled = false

    private var duration: Int { hours * 60 + minutes }
    private var end: Date { start.addingTimeInterval(TimeInterval(duration * 60)) }
    private var subject: StudySubject? { plan.subjects.first { $0.id == subjectID } }
    private var allowedDisciplines: [NBEODiscipline] { subject?.nbeo?.disciplines ?? [] }

    /// The discipline that actually applies to the chosen area: the only one if the
    /// area has a single discipline, her pick if it belongs to this area, else none.
    /// Derived on every render, so switching areas quickly can't leave a stale value.
    private var effectiveDiscipline: NBEODiscipline? {
        let allowed = allowedDisciplines
        if allowed.count == 1 { return allowed[0] }
        guard let d = discipline, allowed.contains(d) else { return nil }
        return d
    }

    private var disciplineSelection: Binding<NBEODiscipline?> {
        Binding(get: { effectiveDiscipline }, set: { discipline = $0 })
    }

    private var problem: String? {
        if duration < 1 { return "Add how long you studied." }
        if end > Date().addingTimeInterval(60) { return "That session ends in the future. Pick an earlier start." }
        return nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Started", selection: $start, in: ...Date(), displayedComponents: [.date, .hourAndMinute])
                    HStack(spacing: 0) {
                        Picker("Hours", selection: $hours) {
                            ForEach(0..<13) { Text("\($0) h").tag($0) }
                        }
                        .pickerStyle(.wheel)
                        Picker("Minutes", selection: $minutes) {
                            ForEach(Array(stride(from: 0, to: 60, by: 5)), id: \.self) { Text("\($0) min").tag($0) }
                        }
                        .pickerStyle(.wheel)
                    }
                    .frame(height: 130)
                    LabeledContent("Ended", value: end.formatted(date: .omitted, time: .shortened))
                } header: {
                    Text("When")
                } footer: {
                    if let problem { Text(problem).foregroundStyle(Theme.rose) }
                }

                Section("What") {
                    Picker("Area", selection: $subjectID) {
                        Text("No subject").tag(String?.none)
                        ForEach(plan.subjects) { s in
                            Text(s.name).tag(Optional(s.id))
                        }
                    }
                    .pickerStyle(.navigationLink)

                    if allowedDisciplines.count > 1 {
                        Picker("Discipline", selection: disciplineSelection) {
                            Text("Not set").tag(NBEODiscipline?.none)
                            ForEach(allowedDisciplines) { d in
                                Text(d.short).tag(Optional(d))
                            }
                        }
                    } else if let only = allowedDisciplines.first {
                        LabeledContent("Discipline", value: only.short)
                    }

                    Picker("How", selection: $activity) {
                        Text("Not set").tag(StudyActivity?.none)
                        ForEach(StudyActivity.allCases) { a in
                            Label(a.label, systemImage: a.icon).tag(Optional(a))
                        }
                    }
                }

                Section {
                    Toggle("I stopped early (the tree withers)", isOn: $withered)
                        .tint(Theme.rose)
                } footer: {
                    Text("Logged sessions grow trees and count toward stats, streaks and goals. They’re marked as logged manually, and don’t send the live planted/died notifications.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.wine1)
            .navigationTitle("Log a session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(problem != nil)
                }
            }
            .onAppear {
                // onAppear also fires when returning from the Area list, so only prefill once.
                guard !prefilled else { return }
                prefilled = true
                subjectID = garden.studyTag?.subjectID
                discipline = garden.discipline
                activity = garden.activity
            }
        }
        .presentationDragIndicator(.visible)
    }

    private func save() {
        garden.logSession(
            end: end, minutes: duration,
            tag: subject.map { plan.tag(for: $0) },
            activity: activity,
            discipline: effectiveDiscipline,
            withered: withered
        )
        dismiss()
    }
}
