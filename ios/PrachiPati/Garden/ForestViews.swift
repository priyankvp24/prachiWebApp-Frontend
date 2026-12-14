import SwiftUI

// MARK: - Isometric forest

/// Platform + fill order for `count` trees. Both sides grow together (≈√count)
/// so the diamond expands in all four directions — same maths as the website.
struct ForestLayout {
    static let dx: CGFloat = 40, dy: CGFloat = 20
    static let ox: CGFloat = 310, oy: CGFloat = 100

    let side: Int
    let n, e, s, w: CGPoint
    let positions: [(col: Int, row: Int)]
    let viewBox: CGRect

    init(count: Int) {
        let side = max(5, Int(ceil(sqrt(Double(count + 1)))))
        self.side = side
        let ox = Self.ox, oy = Self.oy, dx = Self.dx, dy = Self.dy
        let cs = CGFloat(side)
        n = CGPoint(x: ox, y: oy)
        e = CGPoint(x: ox + cs * dx, y: oy + cs * dy)
        s = CGPoint(x: ox, y: oy + 2 * cs * dy)
        w = CGPoint(x: ox - cs * dx, y: oy + cs * dy)

        var all: [(col: Int, row: Int)] = []
        for r in 0..<side { for c in 0..<side { all.append((c, r)) } }
        let mid = Double(side - 1) / 2
        all.sort { a, b in
            let da = pow(Double(a.col) - mid, 2) + pow(Double(a.row) - mid, 2)
            let db = pow(Double(b.col) - mid, 2) + pow(Double(b.row) - mid, 2)
            return da < db
        }
        positions = all

        let pad: CGFloat = 100
        viewBox = CGRect(x: w.x - pad, y: 0, width: (e.x - w.x) + 2 * pad, height: s.y + 80)
    }

    func iso(col: Int, row: Int) -> CGPoint {
        CGPoint(x: Self.ox + CGFloat(col - row) * Self.dx, y: Self.oy + CGFloat(col + row + 1) * Self.dy)
    }
}

struct IsometricForestView: View {
    let trees: [Tree]
    var onSelect: (Tree) -> Void

    private struct Item { let tree: Tree; let depth: Int; let point: CGPoint }

    private var layout: ForestLayout { ForestLayout(count: trees.count) }

    private func makeItems(_ layout: ForestLayout) -> [Item] {
        trees.enumerated().map { i, tree in
            let pos = layout.positions[i]
            let base = layout.iso(col: pos.col, row: pos.row)
            let jx = CGFloat(TreeArt.sr(tree.id, 25) - 12)
            let jy = CGFloat(TreeArt.sr(tree.id &* 7, 13) - 6)
            return Item(tree: tree, depth: pos.col + pos.row, point: CGPoint(x: base.x + jx, y: base.y + jy))
        }
        .sorted { $0.depth < $1.depth } // painter's order
    }

    var body: some View {
        let layout = self.layout
        let items = makeItems(layout)
        let vb = layout.viewBox

        GeometryReader { geo in
            let k = geo.size.width / vb.width
            Canvas { ctx, _ in
                ctx.scaleBy(x: k, y: k)
                ctx.translateBy(x: -vb.minX, y: -vb.minY)
                Self.drawPlatform(ctx, layout)
                for item in items {
                    if item.tree.isDead {
                        TreeArt.drawDead(ctx, at: item.point, seed: item.tree.id)
                    } else {
                        TreeArt.drawTree(ctx, at: item.point, species: item.tree.treeSpecies, minutes: item.tree.minutes)
                    }
                }
            }
            .contentShape(Rectangle())
            .gesture(SpatialTapGesture().onEnded { tap in
                let x = tap.location.x / k + vb.minX
                let y = tap.location.y / k + vb.minY
                // Topmost (last painted) tree whose crown contains the tap
                if let hit = items.last(where: { item in
                    let nx = (x - item.point.x) / 22, ny = (y - (item.point.y - 18)) / 30
                    return nx * nx + ny * ny <= 1
                }) {
                    Haptics.soft()
                    onSelect(hit.tree)
                }
            })
        }
        .aspectRatio(vb.width / vb.height, contentMode: .fit)
    }

    private static func drawPlatform(_ ctx: GraphicsContext, _ l: ForestLayout) {
        let d: CGFloat = 40
        func poly(_ pts: [CGPoint]) -> Path {
            var p = Path()
            p.addLines(pts)
            p.closeSubpath()
            return p
        }
        func line(_ a: CGPoint, _ b: CGPoint) -> Path {
            var p = Path()
            p.move(to: a); p.addLine(to: b)
            return p
        }
        func down(_ p: CGPoint, _ by: CGFloat) -> CGPoint { CGPoint(x: p.x, y: p.y + by) }
        func mid(_ a: CGPoint, _ b: CGPoint) -> CGPoint { CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2) }
        let (n, e, s, w) = (l.n, l.e, l.s, l.w)

        // Left dirt wall
        ctx.fill(poly([w, s, down(s, d), down(w, d)]), with: .color(Color(hex: 0xA07828)))
        ctx.fill(poly([w, s, down(s, d - 10), down(w, d - 10)]), with: .color(Color(hex: 0xC09040)))
        ctx.fill(poly([w, s, down(s, d - 20), down(w, d - 20)]), with: .color(Color(hex: 0xD8A852)))
        // Right dirt wall
        ctx.fill(poly([s, e, down(e, d), down(s, d)]), with: .color(Color(hex: 0x785018)))
        ctx.fill(poly([s, e, down(e, d - 10), down(s, d - 10)]), with: .color(Color(hex: 0x8C6028)))
        // Grass top
        ctx.fill(poly([n, e, s, w]), with: .color(Color(hex: 0x5EC244)))
        ctx.stroke(line(n, e), with: .color(Color(hex: 0x78D858, opacity: 0.7)), lineWidth: 3.5)
        ctx.stroke(line(n, w), with: .color(Color(hex: 0x78D858, opacity: 0.7)), lineWidth: 3.5)
        ctx.fill(poly([n, mid(n, e), mid(n, s), mid(n, w)]), with: .color(Color(hex: 0x6ED04A, opacity: 0.25)))
        ctx.stroke(line(w, s), with: .color(Color(hex: 0x44A02C, opacity: 0.4)), lineWidth: 1.5)
        ctx.stroke(line(s, e), with: .color(Color(hex: 0x44A02C, opacity: 0.4)), lineWidth: 1.5)
    }
}

// MARK: - Daily view

struct DailyView: View {
    let trees: [Tree]
    var onSelect: (Tree) -> Void

    private var days: [(key: String, trees: [Tree])] {
        Dictionary(grouping: trees, by: { NYC.dayKey($0.date) })
            .map { (key: $0.key, trees: $0.value.sorted { $0.id < $1.id }) }
            .sorted { $0.key > $1.key }
    }

    var body: some View {
        LazyVStack(spacing: 10) {
            ForEach(days, id: \.key) { day in
                DayCard(key: day.key, trees: day.trees, onSelect: onSelect)
            }
        }
    }
}

private struct DayCard: View {
    let key: String
    let trees: [Tree]
    var onSelect: (Tree) -> Void

    private var label: String {
        let now = Date()
        if key == NYC.dayKey(now) { return "Today" }
        if key == NYC.dayKey(now.addingTimeInterval(-86_400)) { return "Yesterday" }
        guard let first = trees.first else { return key }
        let f = DateFormatter()
        f.timeZone = NYC.timeZone
        f.dateFormat = "EEE, MMM d"
        return f.string(from: first.date)
    }

    var body: some View {
        let minutes = trees.reduce(0) { $0 + $1.minutes }
        let live = trees.filter { !$0.isDead }.count
        let dead = trees.count - live

        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(label).font(.display(17, weight: .semibold)).foregroundStyle(.white)
                Spacer()
                HStack(spacing: 5) {
                    Text("\(minutes)").fontWeight(.semibold).foregroundStyle(.white) + Text(" min")
                    if live > 0 { Text("·").foregroundStyle(.white.opacity(0.25)); Text("\(live) 🌳") }
                    if dead > 0 { Text("·").foregroundStyle(.white.opacity(0.25)); Text("\(dead) 🥀") }
                }
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.55))
            }

            DayTimeline(trees: trees)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 34), spacing: 4)], alignment: .leading, spacing: 6) {
                ForEach(trees) { tree in
                    Button { Haptics.soft(); onSelect(tree) } label: {
                        TreeThumb(tree: tree, height: 44)
                            .frame(maxWidth: .infinity)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressScaleStyle(scale: 0.9))
                }
            }
        }
        .padding(EdgeInsets(top: 16, leading: 18, bottom: 14, trailing: 18))
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(.white.opacity(0.11)))
    }
}

/// A 24-hour bar where width is minutes of the day (NYC time).
private struct DayTimeline: View {
    let trees: [Tree]

    var body: some View {
        VStack(spacing: 4) {
            Canvas { ctx, size in
                let k = size.width / 1440
                let bar = Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 5)
                ctx.fill(bar, with: .color(.white.opacity(0.08)))
                var inner = ctx
                inner.clip(to: bar)
                for tree in trees {
                    let end = CGFloat(NYC.minuteOfDay(tree.date))
                    let start = max(0, end - CGFloat(tree.minutes))
                    let rect = CGRect(x: start * k, y: 0, width: max(end - start, 4) * k, height: size.height)
                    inner.fill(Path(rect), with: .color((tree.isDead ? Color(hex: 0xC04030) : Color(hex: 0x4EC86A)).opacity(0.88)))
                }
                for h in 1..<24 {
                    var p = Path()
                    p.move(to: CGPoint(x: CGFloat(h * 60) * k, y: 0))
                    p.addLine(to: CGPoint(x: CGFloat(h * 60) * k, y: size.height))
                    inner.stroke(p, with: .color(.black.opacity(0.18)), lineWidth: h % 6 == 0 ? 1.5 : 0.75)
                }
            }
            .frame(height: 26)

            HStack {
                ForEach(["12a", "6a", "12p", "6p", "12a"].indices, id: \.self) { i in
                    if i > 0 { Spacer() }
                    Text(["12a", "6a", "12p", "6p", "12a"][i])
                }
            }
            .font(.system(size: 10))
            .foregroundStyle(.white.opacity(0.3))
        }
    }
}

// MARK: - Tree detail

struct TreeDetailSheet: View {
    @Environment(GardenModel.self) private var garden
    @Environment(\.dismiss) private var dismiss
    let tree: Tree
    @State private var confirmDelete = false

    private var dateText: String {
        let f = DateFormatter()
        f.dateFormat = "MMM d, yyyy 'at' h:mm a"
        return f.string(from: tree.date)
    }

    private var durationText: String {
        let m = tree.minutes
        if m == 0 { return "less than a minute" }
        if m < 60 { return "\(m) min" }
        let h = m / 60, r = m % 60
        return r == 0 ? "\(h)h" : "\(h)h \(r)m"
    }

    var body: some View {
        VStack(spacing: 18) {
            TreeThumb(tree: tree, height: 92)
                .padding(.top, 28)
            Text(tree.isDead ? "Withered tree" : tree.treeSpecies.name)
                .font(.display(24, weight: .regular))
                .foregroundStyle(.white)
            if let subject = tree.subject {
                Text([subject, tree.studyActivity?.label].compactMap { $0 }.joined(separator: " · "))
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
            }
            HStack(alignment: .top, spacing: 28) {
                detail(tree.isDead ? "Died" : "Planted", dateText)
                detail(tree.isDead ? "Studied for" : "Session", durationText)
            }
            if tree.isManual {
                HStack(spacing: 16) {
                    Label("Logged manually", systemImage: "square.and.pencil")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.6))
                    Button("Delete", role: .destructive) { confirmDelete = true }
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color(hex: 0xFFB4B4))
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .presentationDetents([.height((tree.subject == nil ? 300 : 330) + (tree.isManual ? 36 : 0))])
        .confirmationDialog("Delete this logged session?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete session", role: .destructive) {
                garden.deleteTree(tree.id)
                dismiss()
            }
        }
        .presentationDragIndicator(.visible)
        .presentationBackground(Color(hex: 0x0E3027))
    }

    private func detail(_ key: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Eyebrow(text: key, color: .white.opacity(0.45))
            Text(value).font(.system(size: 15)).foregroundStyle(.white.opacity(0.92))
                .multilineTextAlignment(.center)
        }
    }
}

// MARK: - Shared button styles

struct PressScaleStyle: ButtonStyle {
    var scale: CGFloat = 0.97
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .animation(.easeOut(duration: configuration.isPressed ? 0.09 : 0.3), value: configuration.isPressed)
    }
}
