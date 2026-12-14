import SwiftUI

// MARK: - Garden chip + countdown

/// "Studying: Glaucoma · Questions" — tap to choose what this session is for.
struct StudyChip: View {
    @Environment(GardenModel.self) private var garden
    @State private var picking = false

    var body: some View {
        Button {
            Haptics.tick()
            picking = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: garden.activity?.icon ?? "book.closed")
                    .font(.system(size: 13))
                if let tag = garden.studyTag {
                    Text(tag.subject).fontWeight(.semibold)
                    if let activity = garden.activity {
                        Text("· \(activity.short)").opacity(0.8)
                    }
                } else {
                    Text("What are you studying?")
                }
                Image(systemName: "chevron.down").font(.system(size: 10, weight: .semibold)).opacity(0.7)
            }
            .font(.system(size: 14))
            .foregroundStyle(.white)
            .lineLimit(1)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(.white.opacity(0.14), in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.28)))
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel(garden.studyTag.map { "Studying \($0.subject). Change subject" } ?? "Choose a subject")
        .sheet(isPresented: $picking) { SubjectPickerSheet() }
    }
}

/// "Part II · PAM — 42 days to go". Tap to open the study plan.
struct ExamCountdownPill: View {
    @Environment(StudyPlan.self) private var plan
    @State private var showPlan = false

    var body: some View {
        Button {
            showPlan = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "graduationcap").font(.system(size: 12))
                Text(label).font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(.white.opacity(0.85))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.black.opacity(0.12), in: Capsule())
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showPlan) {
            NavigationStack { StudyPlanView(showsDone: true) }
        }
    }

    private var label: String {
        let exam = "NBEO \(plan.exam.title)"
        guard let days = plan.daysToExam else { return "\(exam) · set your test date" }
        if days > 1 { return "\(exam) · \(days) days to go" }
        if days == 1 { return "\(exam) · tomorrow" }
        if days == 0 { return "\(exam) · today — you’ve got this" }
        return exam
    }
}

// MARK: - Subject picker

struct SubjectPickerSheet: View {
    @Environment(GardenModel.self) private var garden
    @Environment(StudyPlan.self) private var plan
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let week = StudyPlan.minutesBySubject(garden.forest, since: StudyPlan.weekStart())

        NavigationStack {
            List {
                Section {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(StudyActivity.allCases) { a in
                            let on = garden.activity == a
                            Button {
                                Haptics.tick()
                                garden.activity = on ? nil : a
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: a.icon).font(.system(size: 13))
                                    Text(a.label).font(.system(size: 13, weight: .medium)).lineLimit(1).minimumScaleFactor(0.8)
                                    Spacer(minLength: 0)
                                }
                                .foregroundStyle(on ? Theme.wine1 : Theme.ink)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(on ? Theme.ink : Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                } header: {
                    Text("How are you studying?")
                }

                Section {
                    row(title: "No subject", subtitle: "Just focus · grows an oak", species: .oak, selected: garden.studyTag == nil) {
                        garden.studyTag = nil
                    }
                    ForEach(plan.subjects) { s in
                        let minutes = week[s.id] ?? 0
                        let subtitle = s.weeklyGoal > 0
                            ? "\(formatMinutes(minutes)) of \(formatMinutes(s.weeklyGoal)) this week"
                            : (minutes > 0 ? "\(formatMinutes(minutes)) this week" : "Not studied this week")
                        row(title: s.name, subtitle: subtitle, species: s.species, selected: garden.studyTag?.subjectID == s.id) {
                            garden.studyTag = plan.tag(for: s)
                        }
                    }
                } header: {
                    Text("NBEO \(plan.exam.title)")
                } footer: {
                    NavigationLink("Edit subjects, goals and test date") { StudyPlanView(showsDone: false) }
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.rose)
                        .padding(.top, 8)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.wine1)
            .navigationTitle("This session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func row(title: String, subtitle: String, species: TreeSpecies, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tick()
            action()
        } label: {
            HStack(spacing: 12) {
                SpeciesThumb(species: species)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 16)).foregroundStyle(Theme.ink)
                    Text(subtitle).font(.system(size: 12)).foregroundStyle(Theme.ink3)
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.rose)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(Color.white.opacity(0.06))
    }
}

// MARK: - Study plan

struct StudyPlanView: View {
    @Environment(GardenModel.self) private var garden
    @Environment(StudyPlan.self) private var plan
    @Environment(\.dismiss) private var dismiss
    var showsDone: Bool

    @State private var pendingExam: ExamPreset?
    @State private var newSubject = ""
    @State private var renaming: StudySubject?
    @State private var renameText = ""
    @State private var confirmReset = false

    var body: some View {
        @Bindable var plan = plan
        let week = StudyPlan.minutesBySubject(garden.forest, since: StudyPlan.weekStart())
        let last = StudyPlan.lastStudied(garden.forest)
        let weekAgo = Date().addingTimeInterval(-7 * 86_400)
        let stale = plan.subjects.filter { (last[$0.id] ?? .distantPast) < weekAgo }

        List {
            // Exam + date
            Section {
                Menu {
                    ForEach(ExamPreset.allCases) { e in
                        Button {
                            if e != plan.exam { pendingExam = e }
                        } label: {
                            if e == plan.exam { Label(e.title, systemImage: "checkmark") } else { Text(e.title) }
                        }
                    }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("NBEO \(plan.exam.title)").font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.ink)
                            Text(plan.exam.fullName).font(.system(size: 13)).foregroundStyle(Theme.ink3)
                        }
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down").font(.system(size: 12)).foregroundStyle(Theme.ink3)
                    }
                }

                Toggle(isOn: Binding(
                    get: { plan.examDate != nil },
                    set: { plan.examDate = $0 ? (plan.examDate ?? Date().addingTimeInterval(60 * 86_400)) : nil }
                )) {
                    Text("Test date").foregroundStyle(Theme.ink)
                }
                .tint(Theme.rose)

                if plan.examDate != nil {
                    DatePicker("Date", selection: Binding(
                        get: { plan.examDate ?? Date() },
                        set: { plan.examDate = $0 }
                    ), in: Date()..., displayedComponents: .date)
                    .foregroundStyle(Theme.ink)
                    if let days = plan.daysToExam, days >= 0 {
                        Text(days == 0 ? "It’s exam day. You’ve got this." : "\(days) day\(days == 1 ? "" : "s") to go")
                            .font(.display(22))
                            .foregroundStyle(Theme.rose)
                    }
                }
            } header: {
                Text("Exam")
            }
            .listRowBackground(Color.white.opacity(0.06))

            // This week
            Section {
                ForEach(plan.subjects) { s in
                    WeeklyMeterRow(name: s.name, minutes: week[s.id] ?? 0, goal: s.weeklyGoal)
                }
                let total = plan.subjects.reduce(0) { $0 + (week[$1.id] ?? 0) }
                HStack {
                    Text("Total").font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.ink)
                    Spacer()
                    Text(plan.weeklyGoalTotal > 0
                         ? "\(formatMinutes(total)) of \(formatMinutes(plan.weeklyGoalTotal))"
                         : formatMinutes(total))
                        .font(.system(size: 15, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(Theme.ink)
                }
            } header: {
                Text("This week")
            } footer: {
                Text("Weeks start on Monday (New York time). Withered sessions still count as study time.")
            }
            .listRowBackground(Color.white.opacity(0.06))

            // Needs attention
            if !stale.isEmpty {
                Section {
                    ForEach(stale) { s in
                        HStack {
                            Image(systemName: "exclamationmark.circle").foregroundStyle(Theme.rose)
                            Text(s.name).foregroundStyle(Theme.ink)
                            Spacer()
                            Text(last[s.id].map { "last \($0.formatted(.relative(presentation: .named)))" } ?? "not yet studied")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.ink3)
                        }
                    }
                } header: {
                    Text("Not studied in 7 days")
                }
                .listRowBackground(Color.white.opacity(0.06))
            }

            // Subjects + goals
            Section {
                ForEach(plan.subjects) { s in
                    HStack(spacing: 12) {
                        Menu {
                            ForEach(TreeSpecies.allCases) { sp in
                                Button {
                                    plan.setSpecies(s.id, sp)
                                } label: {
                                    if sp == s.species { Label(sp.name, systemImage: "checkmark") } else { Text(sp.name) }
                                }
                            }
                        } label: {
                            SpeciesThumb(species: s.species)
                        }
                        .accessibilityLabel("Tree for \(s.name): \(s.species.name). Change tree")
                        Button {
                            renameText = s.name
                            renaming = s
                        } label: {
                            Text(s.name).foregroundStyle(Theme.ink).multilineTextAlignment(.leading)
                        }
                        .buttonStyle(.plain)
                        Spacer()
                        Stepper(value: Binding(
                            get: { s.weeklyGoal },
                            set: { plan.setGoal(s.id, minutes: $0) }
                        ), in: 0...(20 * 60), step: 30) {
                            Text(s.weeklyGoal == 0 ? "No goal" : "\(formatMinutes(s.weeklyGoal))/wk")
                                .font(.system(size: 13))
                                .monospacedDigit()
                                .foregroundStyle(Theme.ink2)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        .fixedSize()
                    }
                }
                .onDelete { plan.remove(at: $0) }
                .onMove { plan.move(from: $0, to: $1) }

                HStack {
                    TextField("Add a subject", text: $newSubject)
                        .foregroundStyle(Theme.ink)
                        .submitLabel(.done)
                        .onSubmit(addSubject)
                    Button("Add", action: addSubject)
                        .disabled(newSubject.trimmingCharacters(in: .whitespaces).isEmpty)
                        .foregroundStyle(Theme.rose)
                }

                Button("Reset to the starter list", role: .destructive) { confirmReset = true }
            } header: {
                Text("Subjects & weekly goals")
            } footer: {
                Text("A starting point, not NBEO’s official outline — rename, reorder or add subjects to match the current blueprint. Tap a tree to change it, a name to rename it; swipe to delete.")
            }
            .listRowBackground(Color.white.opacity(0.06))
        }
        .scrollContentBackground(.hidden)
        .background(WineBackground())
        .navigationTitle("Study plan")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showsDone {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            ToolbarItem(placement: .primaryAction) { EditButton() }
        }
        .confirmationDialog(
            "Switch to \(pendingExam?.title ?? "")?",
            isPresented: Binding(get: { pendingExam != nil }, set: { if !$0 { pendingExam = nil } }),
            titleVisibility: .visible
        ) {
            Button("Use the \(pendingExam?.title ?? "") subject list") {
                if let e = pendingExam { plan.switchExam(to: e, replaceSubjects: true) }
                pendingExam = nil
            }
            Button("Keep my current subjects") {
                if let e = pendingExam { plan.switchExam(to: e, replaceSubjects: false) }
                pendingExam = nil
            }
        } message: {
            Text("Past sessions keep their subjects either way.")
        }
        .confirmationDialog("Replace your subjects with the starter list?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Reset subjects and goals", role: .destructive) { plan.resetSubjects() }
        } message: {
            Text("Past sessions keep their subjects.")
        }
        .alert("Rename subject", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("Name", text: $renameText)
            Button("Save") {
                if let s = renaming { plan.rename(s.id, to: renameText) }
                renaming = nil
            }
            Button("Cancel", role: .cancel) { renaming = nil }
        }
    }

    private func addSubject() {
        plan.addSubject(newSubject)
        newSubject = ""
        Haptics.tick()
    }
}

/// One row of the weekly meter list: name, a bar against its own goal, and the figure.
private struct WeeklyMeterRow: View {
    let name: String
    let minutes: Int
    let goal: Int

    var body: some View {
        let fraction = goal > 0 ? min(1, Double(minutes) / Double(goal)) : 0
        let done = goal > 0 && minutes >= goal

        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(name).font(.system(size: 15)).foregroundStyle(Theme.ink).lineLimit(1)
                Spacer()
                if done { Image(systemName: "checkmark.circle.fill").font(.system(size: 13)).foregroundStyle(StatsColors.grown) }
                Text(goal > 0 ? "\(formatMinutes(minutes)) / \(formatMinutes(goal))" : formatMinutes(minutes))
                    .font(.system(size: 13))
                    .monospacedDigit()
                    .foregroundStyle(Theme.ink2)
            }
            if goal > 0 {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(StatsColors.grown.opacity(0.18))
                        Capsule().fill(StatsColors.grown).frame(width: max(fraction > 0 ? 8 : 0, geo.size.width * fraction))
                    }
                }
                .frame(height: 8)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

/// A small tree in a soft circle, used to show which tree a subject grows.
struct SpeciesThumb: View {
    let species: TreeSpecies
    var size: CGFloat = 40

    var body: some View {
        ZStack(alignment: .bottom) {
            Circle().fill(Color(hex: 0x4BAA76, opacity: 0.16))
            TreeGlyph(kind: .tree(species, minutes: 45, sizeMinutes: 30))
                .scaleEffect(size / 70, anchor: TreeGlyph.baseAnchor)
                .frame(width: size, height: size * 0.92, alignment: .bottom)
                // The glyph's base sits 10pt above its bottom edge; put it just above the circle's floor.
                .offset(y: 10 - size * 0.14)
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}
