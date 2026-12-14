import SwiftUI

/// Cream disc with a soil mound, an oak that grows with the session, a
/// progress ring and (while setting up) a draggable knob. Drawn in a 300 × 300
/// space like the web SVG, then scaled to `side`.
struct FocusDial: View {
    @Environment(GardenModel.self) private var model
    let side: CGFloat

    @State private var dragging = false
    @State private var sway = false
    @State private var breathe = false

    private static let ringR: CGFloat = 134
    private static let discR: CGFloat = 112
    private static let treeBase = CGPoint(x: 150, y: 212)
    private static let treeZoom: CGFloat = 2.3

    private var phase: GardenPhase { model.phase }
    private var growing: Bool { phase == .growing }
    private var dead: Bool { phase == .dead }

    private var displayedMinutes: Int { phase == .setup ? model.selectedMinutes : model.sessionMinutes }

    private var treeScale: CGFloat {
        if dead { return Self.treeZoom * 1.25 }
        let sizeFrac = TreeArt.oakScale(minutes: displayedMinutes) / 1.4
        let growth: CGFloat = growing ? 0.22 + 0.78 * CGFloat(model.progress) : 1
        return Self.treeZoom * sizeFrac * growth
    }

    private var showSprout: Bool { growing && model.progress < 0.08 }

    var body: some View {
        let ring = max(model.ringFraction, 0.0001)

        ZStack {
            // Soft breathing halo
            Circle()
                .fill(.white.opacity(phase == .complete ? 0.16 : 0.07))
                .frame(width: 292, height: 292)
                .scaleEffect(growing ? (breathe ? 1.03 : 0.97) : 1)
                .opacity(growing ? (breathe ? 1 : 0.6) : 1)

            // Track + progress
            Circle()
                .stroke(.white.opacity(0.2), lineWidth: 10)
                .frame(width: Self.ringR * 2, height: Self.ringR * 2)
            Circle()
                .trim(from: 0, to: ring)
                .stroke(dead ? Color(hex: 0xFFD6C4, opacity: 0.75) : Theme.leaf,
                        style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: Self.ringR * 2, height: Self.ringR * 2)
                .animation(dragging ? nil : (growing ? .linear(duration: 0.25) : Theme.easeOut), value: ring)

            // Disc
            Circle()
                .fill(RadialGradient(
                    colors: dead ? [Color(hex: 0xECE4D8), Color(hex: 0xCDBFAC)] : [Color(hex: 0xFDF7E6), Color(hex: 0xEEDFBD)],
                    center: UnitPoint(x: 0.5, y: 0.34), startRadius: 0, endRadius: Self.discR * 2 * 0.72
                ))
                .frame(width: Self.discR * 2, height: Self.discR * 2)
                .shadow(color: Color(hex: 0x0B3328, opacity: 0.28), radius: 12, y: 10)

            soil

            // Tree
            ZStack {
                TreeGlyph(kind: .sprout)
                    .scaleEffect(1.1, anchor: TreeGlyph.baseAnchor)
                    .opacity(showSprout ? 1 : 0)
                TreeGlyph(kind: .tree(model.currentSpecies, minutes: displayedMinutes, sizeMinutes: 60))
                    .opacity(showSprout || dead ? 0 : 1)
                TreeGlyph(kind: .dead(seed: 7))
                    .scaleEffect(0.82, anchor: TreeGlyph.baseAnchor)
                    .opacity(dead ? 1 : 0)
            }
            .animation(.easeOut(duration: 0.9), value: showSprout)
            .animation(.easeOut(duration: 0.9), value: dead)
            .rotationEffect(.degrees(dead ? 0 : (sway ? 1.2 : -1.2)), anchor: TreeGlyph.baseAnchor)
            .scaleEffect(treeScale, anchor: TreeGlyph.baseAnchor)
            .animation(growing ? .linear(duration: 0.25) : .timingCurve(0.22, 1, 0.36, 1, duration: 0.7), value: treeScale)
            .position(x: Self.treeBase.x, y: Self.treeBase.y - TreeGlyph.base.y + TreeGlyph.size.height / 2)

            // Knob
            if phase == .setup {
                let a = CGFloat(ring) * 2 * .pi - .pi / 2
                ZStack {
                    Circle().fill(.white).frame(width: 28, height: 28)
                        .scaleEffect(dragging ? 1.15 : 1)
                    Circle().fill(Color(hex: 0x3F9E84)).frame(width: 9, height: 9)
                }
                .shadow(color: Color(hex: 0x0B3328, opacity: 0.35), radius: 3, y: 2)
                .position(x: 150 + Self.ringR * cos(a), y: 150 + Self.ringR * sin(a))
                .animation(dragging ? nil : Theme.easeOut, value: ring)
                .animation(Theme.easeOut, value: dragging)
                .transition(.opacity)
            }
        }
        .frame(width: 300, height: 300)
        .scaleEffect(side / 300)
        .frame(width: side, height: side)
        .contentShape(Circle())
        .gesture(dragGesture, including: phase == .setup ? .all : .subviews)
        .accessibilityElement()
        .accessibilityLabel(phase == .setup ? "Focus time" : "Tree growth")
        .accessibilityValue(phase == .setup ? "\(model.selectedMinutes) minutes" : "\(Int(model.progress * 100)) percent")
        .accessibilityAdjustableAction { direction in
            guard phase == .setup else { return }
            switch direction {
            case .increment: model.setMinutes(model.selectedMinutes + GardenModel.step)
            case .decrement: model.setMinutes(model.selectedMinutes - GardenModel.step)
            @unknown default: break
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 3.5).repeatForever(autoreverses: true)) { sway = true }
            withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) { breathe = true }
        }
    }

    private var soil: some View {
        Canvas { ctx, _ in
            ctx.clip(to: Path(ellipseIn: CGRect(x: 150 - Self.discR, y: 150 - Self.discR, width: Self.discR * 2, height: Self.discR * 2)))
            func ell(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
            }
            ctx.fill(ell(150, 268, 160, 78), with: .color(Color(hex: 0x6F4529)))
            ctx.fill(ell(150, 250, 118, 50), with: .linearGradient(
                Gradient(colors: [Color(hex: 0xB9855A), Color(hex: 0x7D5031)]),
                startPoint: CGPoint(x: 150, y: 200), endPoint: CGPoint(x: 150, y: 300)
            ))
            ctx.fill(ell(150, 232, 84, 26), with: .color(Color(hex: dead ? 0xA48A6D : 0xC39064)))
            ctx.fill(ell(150, 216, 52, 9), with: .color(Color(hex: dead ? 0x9C8A74 : 0x86C25E, opacity: 0.9)))
            ctx.fill(ell(138, 213, 24, 3.5), with: .color(.white.opacity(dead ? 0.08 : 0.22)))
        }
        .frame(width: 300, height: 300)
        .allowsHitTesting(false)
    }

    // MARK: Dragging the knob

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard model.phase == .setup else { return }
                if !dragging {
                    let scale = side / 300
                    let d = hypot(value.startLocation.x - side / 2, value.startLocation.y - side / 2) / scale
                    guard d >= 92 else { return } // the inner disc isn't a handle
                    dragging = true
                }
                model.setMinutes(minutes(at: value.location))
            }
            .onEnded { _ in dragging = false }
    }

    private func minutes(at p: CGPoint) -> Int {
        let dx = p.x - side / 2, dy = p.y - side / 2
        var deg = Double(atan2(dx, -dy)) * 180 / .pi
        deg = (deg + 360).truncatingRemainder(dividingBy: 360)
        let maxT = GardenModel.maxMinutes, minT = GardenModel.minMinutes, step = GardenModel.step
        var m = Int((deg / 360 * Double(maxT) / Double(step)).rounded()) * step
        let prev = model.selectedMinutes
        // Don't wrap across 12 o'clock: pin to the end you came from.
        if prev >= maxT - 30 && m <= 30 { m = maxT }
        if prev <= minT + 25 && m >= maxT - 25 { m = minT }
        return m == 0 ? maxT : m
    }
}
