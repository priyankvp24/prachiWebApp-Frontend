import SwiftUI

// MARK: - Progress bar

/// Thin bar: mastered (solid) then reviewed (lighter) out of all topics.
struct TopicProgressBar: View {
    let progress: StudyPlan.TopicProgress
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { geo in
            let total = max(progress.total, 1)
            let w = geo.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08))
                HStack(spacing: progress.mastered > 0 && progress.reviewed > 0 ? 2 : 0) {
                    if progress.mastered > 0 {
                        Capsule().fill(StatsColors.grown)
                            .frame(width: w * CGFloat(progress.mastered) / CGFloat(total))
                    }
                    if progress.reviewed > 0 {
                        Capsule().fill(StatsColors.grown.opacity(0.45))
                            .frame(width: w * CGFloat(progress.reviewed) / CGFloat(total))
                    }
                }
            }
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityLabel("\(progress.mastered) mastered, \(progress.reviewed) reviewed, of \(progress.total) topics")
    }
}

// MARK: - Overview (used inside the Study plan)

/// One row per NBEO area, linking to its checklist.
struct ChecklistOverviewSection: View {
    @Environment(StudyPlan.self) private var plan

    var body: some View {
        let overall = plan.overallTopicProgress

        Section {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(overall.done) of \(overall.total) topics")
                        .font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.ink)
                    Spacer()
                    Text("\(Int((overall.fraction * 100).rounded()))%")
                        .font(.system(size: 15, weight: .medium)).monospacedDigit().foregroundStyle(Theme.ink2)
                }
                TopicProgressBar(progress: overall, height: 8)
                Text("\(overall.mastered) mastered · \(overall.reviewed) reviewed")
                    .font(.system(size: 12)).foregroundStyle(Theme.ink3)
            }
            .padding(.vertical, 4)

            ForEach(NBEOBlueprint.partI) { c in
                let subject = plan.subjects.first { $0.nbeo?.id == c.id }
                let p = plan.topicProgress(conditionID: c.id)
                NavigationLink {
                    TopicChecklistView(condition: c)
                } label: {
                    HStack(spacing: 12) {
                        SpeciesThumb(species: subject?.species ?? .oak, size: 32)
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(c.name).font(.system(size: 14)).foregroundStyle(Theme.ink).lineLimit(1)
                                Spacer()
                                Text(p.total == 0 ? "embedded" : "\(p.done)/\(p.total)")
                                    .font(.system(size: 12)).monospacedDigit().foregroundStyle(Theme.ink3)
                            }
                            if p.total > 0 { TopicProgressBar(progress: p) }
                        }
                    }
                }
            }
        } header: {
            Text("Topic checklist · NBEO outline")
        } footer: {
            Text("Every lettered topic from NBEO’s Part I ABS condition-based content outline. Tap a topic to mark it reviewed, tap again for mastered.")
        }
        .listRowBackground(Color.white.opacity(0.06))
    }
}

// MARK: - One area's checklist

struct TopicChecklistView: View {
    @Environment(StudyPlan.self) private var plan
    let condition: NBEOCondition
    @State private var onlyToDo = false

    var body: some View {
        let sections = NBEOOutline.partI[condition.id] ?? []
        let progress = plan.topicProgress(conditionID: condition.id)

        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Text(condition.official)
                        .font(.display(22, weight: .light))
                        .foregroundStyle(Theme.ink)
                    Text("\(condition.items.lowerBound)–\(condition.items.upperBound) of 350 items · \(condition.group.short)")
                        .font(.system(size: 12)).foregroundStyle(Theme.ink3)
                    if progress.total > 0 {
                        TopicProgressBar(progress: progress, height: 8)
                        HStack(spacing: 14) {
                            legend(.mastered, progress.mastered)
                            legend(.reviewed, progress.reviewed)
                            legend(.notStarted, progress.total - progress.done)
                        }
                    }
                }
                .padding(.vertical, 6)
                if progress.total > 0 {
                    Toggle("Only show what’s left", isOn: $onlyToDo)
                        .tint(Theme.rose)
                        .foregroundStyle(Theme.ink)
                }
            }
            .listRowBackground(Color.white.opacity(0.06))

            if sections.isEmpty {
                Section {
                    Text(condition.note ?? "NBEO doesn’t list separate topics for this area.")
                        .font(.system(size: 14)).foregroundStyle(Theme.ink2)
                }
                .listRowBackground(Color.white.opacity(0.06))
            }

            ForEach(sections) { section in
                let topics = section.topics.filter { !onlyToDo || plan.status($0.id) != .mastered }
                if !topics.isEmpty {
                    Section {
                        ForEach(topics) { topic in
                            TopicRow(topic: topic)
                        }
                    } header: {
                        HStack(spacing: 6) {
                            Image(systemName: section.discipline.icon)
                            Text(section.title)
                        }
                    }
                    .listRowBackground(Color.white.opacity(0.06))
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(WineBackground())
        .navigationTitle(condition.name)
        .navigationBarTitleDisplayMode(.inline)
        .animation(Theme.easeOut, value: onlyToDo)
    }

    private func legend(_ status: TopicStatus, _ count: Int) -> some View {
        HStack(spacing: 4) {
            Image(systemName: status.icon).font(.system(size: 11))
                .foregroundStyle(status == .notStarted ? Theme.ink3 : StatsColors.grown)
            Text("\(count) \(status.label.lowercased())").font(.system(size: 11)).foregroundStyle(Theme.ink3)
        }
    }
}

private struct TopicRow: View {
    @Environment(StudyPlan.self) private var plan
    let topic: OutlineTopic

    var body: some View {
        let status = plan.status(topic.id)

        Button {
            Haptics.tick()
            withAnimation(Theme.easeOut) { plan.cycle(topic.id) }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Text(topic.letter)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Theme.ink3)
                    .frame(width: 18, alignment: .leading)
                    .padding(.top, 2)
                Text(topic.title)
                    .font(.system(size: 15))
                    .foregroundStyle(status == .mastered ? Theme.ink2 : Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: status.icon)
                    .font(.system(size: 18))
                    .foregroundStyle(status == .notStarted ? Theme.ink3 : StatsColors.grown)
                    .contentTransition(.symbolEffect(.replace))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            ForEach(TopicStatus.allCases, id: \.self) { s in
                Button {
                    plan.setStatus(topic.id, s)
                } label: {
                    Label(s.label, systemImage: s.icon)
                }
            }
        }
        .accessibilityLabel("\(topic.title), \(status.label)")
        .accessibilityHint("Double-tap to change")
    }
}
