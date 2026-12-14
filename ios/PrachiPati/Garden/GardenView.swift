import SwiftUI

struct GardenView: View {
    @Environment(GardenModel.self) private var model
    @State private var filter: TimeFilter = .all
    @State private var showDaily = false
    @State private var selectedTree: Tree?
    @State private var typingMinutes = false
    @State private var typedMinutes = ""
    @State private var logging = false

    private var focusing: Bool { model.phase == .growing }

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 0) {
                    focusStage(width: geo.size.width)
                        .frame(minHeight: geo.size.height)
                    if !focusing {
                        forestSection
                            .padding(.top, 24)
                            .padding(.bottom, 40)
                            .transition(.opacity.combined(with: .offset(y: 12)))
                    }
                }
                .padding(.horizontal, 20)
            }
            .scrollDisabled(focusing)
            .scrollIndicators(.hidden)
        }
        .background {
            ZStack {
                GardenBackground(focusing: focusing)
                GardenMotes()
            }
        }
        .toolbar(focusing ? .hidden : .visible, for: .tabBar)
        .animation(Theme.easeOut, value: model.phase)
        .sheet(item: $selectedTree) { TreeDetailSheet(tree: $0) }
        .sheet(isPresented: $logging) { ManualLogSheet() }
        .alert("Focus time", isPresented: $typingMinutes) {
            TextField("Minutes", text: $typedMinutes)
                .keyboardType(.numberPad)
            Button("Set") {
                if let m = Int(typedMinutes.filter(\.isNumber)) { model.setMinutes(m) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Type \(GardenModel.minMinutes)–\(GardenModel.maxMinutes) minutes.")
        }
        .persistentSystemOverlays(focusing ? .hidden : .automatic)
    }

    // MARK: Focus stage

    private struct Header: Hashable {
        let eyebrow: String
        let title: String
        let sub: String?
        let quote: Bool
    }

    private var header: Header {
        switch model.phase {
        case .setup:
            Header(eyebrow: "Focus", title: "Plant a tree", sub: "Turn the ring to choose your time", quote: false)
        case .growing:
            Header(eyebrow: model.studyTag.map { "Growing · \($0.subject)" } ?? "Growing",
                   title: GardenModel.quotes[model.quoteIndex], sub: nil, quote: true)
        case .complete:
            Header(eyebrow: "Well done",
                   title: "Your \(model.currentSpecies.name.lowercased()) is planted",
                   sub: model.studyTag.map { "\(model.sessionMinutes) minutes of \($0.subject)" }
                        ?? "\(model.sessionMinutes) minutes of quiet focus",
                   quote: false)
        case .dead:
            Header(eyebrow: "Session ended", title: "Your tree withered", sub: "It’s okay — every forest has a few. Try again.", quote: false)
        }
    }

    private func focusStage(width: CGFloat) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: 12)

            if model.phase == .setup {
                ExamCountdownPill()
                    .padding(.bottom, 14)
                    .transition(.opacity)
            }

            VStack(spacing: 8) {
                Eyebrow(text: header.eyebrow, color: .white.opacity(0.62))
                Text(header.title)
                    .font(header.quote ? .display(23, weight: .light).italic() : .display(34, weight: .light))
                    .foregroundStyle(.white.opacity(header.quote ? 0.92 : 1))
                    .multilineTextAlignment(.center)
                    .lineSpacing(header.quote ? 4 : 0)
                    .frame(maxWidth: 320)
                    .shadow(color: Color(hex: 0x0A3C2D, opacity: 0.25), radius: 12, y: 2)
                if let sub = header.sub {
                    Text(sub)
                        .font(.system(size: 15, weight: .light))
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                }
            }
            .frame(minHeight: 112, alignment: .bottom)
            .id(header)
            .transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: 8)), removal: .opacity))
            .animation(.easeOut(duration: 0.7), value: header)

            if model.phase == .setup {
                StudyChip()
                    .padding(.top, 16)
                    .transition(.opacity)
            }

            FocusDial(side: min(330, width * 0.84))
                .padding(.top, model.phase == .setup ? 14 : 26)
                .padding(.bottom, 8)

            clock
                .padding(.top, 6)
                .padding(.bottom, 22)
                .contentShape(Rectangle())
                .onTapGesture {
                    guard model.phase == .setup else { return }
                    typedMinutes = "\(model.selectedMinutes)"
                    typingMinutes = true
                }
                .accessibilityHint(model.phase == .setup ? "Double-tap to type the minutes" : "")

            actions
                .frame(minHeight: 64, alignment: .top)

            Spacer(minLength: 12)
        }
        .frame(maxWidth: .infinity)
    }

    private var clock: some View {
        let s = model.clockSeconds
        let text = String(format: "%02d:%02d", s / 60, s % 60)
        return Text(text)
            .font(.system(size: 76, weight: .ultraLight))
            .monospacedDigit()
            .tracking(-2)
            .foregroundStyle(.white.opacity(model.phase == .dead ? 0.6 : 1))
            .shadow(color: Color(hex: 0x0A3C2D, opacity: 0.25), radius: 15, y: 4)
            .contentTransition(.numericText(countsDown: model.phase == .growing))
            .animation(.easeOut(duration: 0.3), value: s)
            .accessibilityLabel(model.phase == .growing ? "\(s / 60) minutes \(s % 60) seconds remaining" : "\(s / 60) minutes")
    }

    @ViewBuilder
    private var actions: some View {
        switch model.phase {
        case .setup:
            VStack(spacing: 14) {
                Button("Plant") { model.start() }
                    .buttonStyle(PlantButtonStyle())
                Button {
                    logging = true
                } label: {
                    Label("Log a past session", systemImage: "square.and.pencil")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.85))
                }
                .buttonStyle(.plain)
            }
        case .growing:
            Button(model.confirmGiveUp ? "Tap again to give up" : "Give up") { model.giveUpTapped() }
                .buttonStyle(GiveUpButtonStyle(confirming: model.confirmGiveUp))
                .animation(.easeOut(duration: 0.3), value: model.confirmGiveUp)
        case .complete:
            VStack(spacing: 18) {
                HStack(spacing: 26) {
                    stat(model.liveCount, model.liveCount == 1 ? "tree" : "trees")
                    Rectangle().fill(.white.opacity(0.25)).frame(width: 1, height: 34)
                    stat(model.totalMinutes, "minutes")
                }
                Button("Plant another") { model.reset() }
                    .buttonStyle(PlantButtonStyle())
            }
        case .dead:
            Button("Try again") { model.reset() }
                .buttonStyle(PlantButtonStyle())
        }
    }

    private func stat(_ value: Int, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text("\(value)").font(.display(30)).foregroundStyle(.white)
            Eyebrow(text: label, color: .white.opacity(0.65))
        }
    }

    // MARK: Forest

    private var forestSection: some View {
        let trees = model.trees(in: filter)
        let mins = trees.reduce(0) { $0 + $1.minutes }
        let live = trees.filter { !$0.isDead }.count
        let dead = trees.count - live

        return VStack(spacing: 0) {
            VStack(spacing: 8) {
                Eyebrow(text: "Your forest", color: .white.opacity(0.62))
                Text("Every session, a tree")
                    .font(.display(28, weight: .light))
                    .foregroundStyle(.white)
            }
            .padding(.bottom, 22)

            if model.forest.isEmpty {
                Text("No trees yet — complete a session to grow your first oak.")
                    .font(.system(size: 15, weight: .light))
                    .foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.vertical, 28)
            } else {
                VStack(spacing: 12) {
                    viewToggle
                    filterPills
                }
                .padding(.bottom, 18)

                if trees.isEmpty {
                    Text("No trees in this period.")
                        .font(.system(size: 15, weight: .light))
                        .foregroundStyle(.white.opacity(0.7))
                        .padding(.vertical, 28)
                } else if showDaily {
                    DailyView(trees: trees) { selectedTree = $0 }
                } else {
                    IsometricForestView(trees: trees) { selectedTree = $0 }
                        .padding(EdgeInsets(top: 16, leading: 10, bottom: 10, trailing: 10))
                        .background(
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .fill(Color(hex: 0x0A3228, opacity: 0.35))
                                .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous)
                                    .fill(RadialGradient(colors: [.white.opacity(0.10), .clear], center: .top, startRadius: 0, endRadius: 300)))
                        )
                        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(.white.opacity(0.12)))
                        .shadow(color: Color(hex: 0x05231B, opacity: 0.5), radius: 24, y: 18)
                }

                HStack(spacing: 14) {
                    (Text("\(mins)").fontWeight(.semibold).foregroundStyle(.white) + Text(" min"))
                    dot
                    (Text("\(live)").fontWeight(.semibold).foregroundStyle(.white) + Text(live == 1 ? " tree" : " trees"))
                    if dead > 0 {
                        dot
                        (Text("\(dead)").fontWeight(.semibold).foregroundStyle(.white) + Text(" withered"))
                    }
                }
                .font(.system(size: 15))
                .foregroundStyle(.white.opacity(0.7))
                .padding(.top, 14)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var dot: some View { Circle().fill(.white.opacity(0.3)).frame(width: 4, height: 4) }

    private var viewToggle: some View {
        HStack(spacing: 0) {
            toggleTab("Forest", selected: !showDaily) { showDaily = false }
            toggleTab("Daily", selected: showDaily) { showDaily = true }
        }
        .padding(3)
        .background(.white.opacity(0.07), in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.13)))
    }

    private func toggleTab(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tick()
            withAnimation(Theme.easeOut) { action() }
        } label: {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(selected ? Color.white : Color.white.opacity(0.45))
                .padding(.horizontal, 24)
                .padding(.vertical, 7)
                .background(selected ? Color.white.opacity(0.16) : Color.clear, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private var filterPills: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 6) {
                ForEach(TimeFilter.allCases) { f in
                    let on = f == filter
                    Button {
                        Haptics.tick()
                        withAnimation(Theme.easeOut) { filter = f }
                    } label: {
                        Text(f.label)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(on ? Color.white : Color.white.opacity(0.55))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(.white.opacity(on ? 0.18 : 0.07), in: Capsule())
                            .overlay(Capsule().strokeBorder(.white.opacity(on ? 0.45 : 0.14)))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 2)
        }
        .scrollIndicators(.hidden)
    }
}

// MARK: - Buttons

struct PlantButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold))
            .tracking(0.3)
            .foregroundStyle(Theme.gardenInk)
            .frame(minWidth: 168, minHeight: 54)
            .padding(.horizontal, 20)
            .background(Theme.cream, in: Capsule())
            .shadow(color: Color(hex: 0x083226, opacity: 0.45), radius: 15, y: 12)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: configuration.isPressed ? 0.09 : 0.3), value: configuration.isPressed)
    }
}

struct GiveUpButtonStyle: ButtonStyle {
    var confirming: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(.white.opacity(confirming ? 1 : 0.82))
            .padding(.horizontal, 28)
            .frame(minHeight: 46)
            .background(confirming ? Color(hex: 0xFFB4A0, opacity: 0.2) : .white.opacity(0.06), in: Capsule())
            .background(.ultraThinMaterial.opacity(0.4), in: Capsule())
            .overlay(Capsule().strokeBorder(confirming ? Color(hex: 0xFFC8B9, opacity: 0.7) : .white.opacity(0.32)))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

// MARK: - Drifting pollen motes

struct GardenMotes: View {
    private struct Mote { let x, size, duration, delay, drift: Double }

    private static func hash01(_ n: Int) -> Double {
        let x = sin(Double(n) * 127.1 + 311.7) * 43758.5453
        return x - floor(x)
    }

    private static let motes: [Mote] = (0..<16).map { i in
        Mote(
            x: hash01(i + 1),
            size: 2.5 + hash01(i + 41) * 3.5,
            duration: 16 + hash01(i + 83) * 16,
            delay: hash01(i + 127) * 30,
            drift: hash01(i + 173) * 80 - 40
        )
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                for m in Self.motes {
                    let p = ((t + m.delay).truncatingRemainder(dividingBy: m.duration)) / m.duration
                    let alpha: Double = p < 0.12 ? p / 0.12 * 0.8 : (p < 0.85 ? 0.8 - (p - 0.12) / 0.73 * 0.3 : 0.5 * (1 - (p - 0.85) / 0.15))
                    let x = m.x * size.width + m.drift * p
                    let y = size.height + 20 - p * (size.height * 1.05 + 20)
                    let r = CGRect(x: x - m.size / 2, y: y - m.size / 2, width: m.size, height: m.size)
                    var glow = ctx
                    glow.addFilter(.blur(radius: 3))
                    glow.fill(Path(ellipseIn: r.insetBy(dx: -2, dy: -2)), with: .color(Color(hex: 0xFFFFDC, opacity: 0.35 * alpha)))
                    ctx.fill(Path(ellipseIn: r), with: .color(Color(hex: 0xFFFFF0, opacity: 0.55 * alpha)))
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
