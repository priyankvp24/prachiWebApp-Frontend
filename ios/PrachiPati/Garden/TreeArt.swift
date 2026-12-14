import SwiftUI

/// One tree kind per study subject, so the forest shows what was studied.
enum TreeSpecies: String, Codable, CaseIterable, Identifiable {
    case oak, pine, cherry, maple, birch, cypress, willow, palm, apple, lemon, jacaranda, baobab
    case ginkgo, olive, magnolia, redwood, bamboo, dogwood
    var id: String { rawValue }

    var name: String {
        switch self {
        case .oak: "Oak"
        case .pine: "Pine"
        case .cherry: "Cherry blossom"
        case .maple: "Maple"
        case .birch: "Birch"
        case .cypress: "Cypress"
        case .willow: "Willow"
        case .palm: "Palm"
        case .apple: "Apple tree"
        case .lemon: "Lemon tree"
        case .jacaranda: "Jacaranda"
        case .baobab: "Baobab"
        case .ginkgo: "Ginkgo"
        case .olive: "Olive tree"
        case .magnolia: "Magnolia"
        case .redwood: "Redwood"
        case .bamboo: "Bamboo"
        case .dogwood: "Dogwood"
        }
    }

    /// The order new subjects are given trees in. Oak stays for untagged sessions.
    static let subjectOrder: [TreeSpecies] = [
        .pine, .cherry, .maple, .birch, .cypress, .willow, .palm, .apple, .lemon, .jacaranda, .baobab,
        .ginkgo, .olive, .magnolia, .redwood, .bamboo, .dogwood, .oak,
    ]
}

/// Canvas drawing for the oak, the withered tree and the sprout.
/// Coordinates match the web SVGs: (0, 0) is where the trunk meets the ground
/// and negative y is up.
enum TreeArt {

    /// Deterministic pseudo-random int in 0..<mod for a seed.
    static func sr(_ seed: Int64, _ mod: Int) -> Int {
        let v = UInt64(bitPattern: seed) &* 1_664_525 &+ 1_013_904_223
        return Int((v & 0xFFFF_FFFF) % UInt64(mod))
    }

    /// 0.6 (sapling) → 1.4 (full grown), capped at 60 minutes.
    static func oakScale(minutes: Int) -> CGFloat {
        0.6 + CGFloat(min(minutes, 60)) / 60 * 0.8
    }

    static func oakPalette(minutes: Int) -> (Color, Color, Color) {
        if minutes >= 40 { return (Color(hex: 0x173D1A), Color(hex: 0x215224), Color(hex: 0x2D6A30)) }
        if minutes >= 15 { return (Color(hex: 0x1E5220), Color(hex: 0x2A6E2C), Color(hex: 0x388838)) }
        return (Color(hex: 0x257228), Color(hex: 0x348234), Color(hex: 0x44A044))
    }

    private static func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
    }

    private static func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
    }

    static func drawOak(_ ctx: GraphicsContext, at p: CGPoint, minutes: Int, sizeMinutes: Int? = nil, shadow: Bool = true) {
        drawTree(ctx, at: p, species: .oak, minutes: minutes, sizeMinutes: sizeMinutes, shadow: shadow)
    }

    /// A living tree of any species. Size follows `minutes` (or `sizeMinutes`,
    /// which the dial uses to draw full size and scale as the session grows).
    static func drawTree(_ ctx: GraphicsContext, at p: CGPoint, species: TreeSpecies, minutes: Int,
                         sizeMinutes: Int? = nil, shadow: Bool = true) {
        var c = ctx
        c.translateBy(x: p.x, y: p.y)
        let sc = oakScale(minutes: sizeMinutes ?? minutes)
        let R = 18 * sc, TH = 10 * sc, TW = 5.5 * sc

        if shadow {
            c.fill(ellipse(R * 0.35, R * 0.22, R * 0.88, R * 0.34), with: .color(.black.opacity(0.22)))
        }

        switch species {
        case .oak:
            let (c1, c2, c3) = oakPalette(minutes: minutes)
            trunk(c, TW, TH)
            roundCrown(c, R, TH, c1, c2, c3)
        case .maple:
            trunk(c, TW, TH)
            roundCrown(c, R, TH, Color(hex: 0xB8402A), Color(hex: 0xD95F2E), Color(hex: 0xF0913A))
        case .cherry:
            trunk(c, TW, TH, color: 0x5A3A2A)
            roundCrown(c, R, TH, Color(hex: 0xE98AAE), Color(hex: 0xF3A6C0), Color(hex: 0xF9C6D7))
            dots(c, R, TH, Color.white.opacity(0.75), size: 0.08)
        case .apple:
            trunk(c, TW, TH)
            roundCrown(c, R, TH, Color(hex: 0x2F7A35), Color(hex: 0x3D8F42), Color(hex: 0x52A653))
            dots(c, R, TH, Color(hex: 0xD9423A), size: 0.11)
        case .lemon:
            trunk(c, TW, TH)
            roundCrown(c, R, TH, Color(hex: 0x3B7D3A), Color(hex: 0x4A9246), Color(hex: 0x5DA858))
            dots(c, R, TH, Color(hex: 0xF5D547), size: 0.11)
        case .jacaranda:
            trunk(c, TW, TH, color: 0x5A3A2A)
            roundCrown(c, R, TH, Color(hex: 0x6E54B8), Color(hex: 0x8A6BD1), Color(hex: 0xA88FE3))
        case .pine:
            drawPine(c, R, TH, TW)
        case .birch:
            drawBirch(c, R, TH, TW)
        case .cypress:
            drawCypress(c, R, TH, TW)
        case .willow:
            drawWillow(c, R, TH, TW)
        case .palm:
            drawPalm(c, R, TH, TW)
        case .baobab:
            drawBaobab(c, R, TH, TW)
        case .ginkgo:
            trunk(c, TW, TH)
            roundCrown(c, R, TH, Color(hex: 0xC9A227), Color(hex: 0xE0B83A), Color(hex: 0xF2D35B))
        case .olive:
            trunk(c, TW, TH, color: 0x6E5A44)
            roundCrown(c, R, TH, Color(hex: 0x6F8B5E), Color(hex: 0x86A274), Color(hex: 0x9DB88B))
            dots(c, R, TH, Color(hex: 0x3E4A2A), size: 0.07)
        case .magnolia:
            trunk(c, TW, TH, color: 0x5A3A2A)
            roundCrown(c, R, TH, Color(hex: 0x2F6B45), Color(hex: 0x3A7E52), Color(hex: 0x4C9363))
            dots(c, R, TH, Color(hex: 0xF6E3EA), size: 0.15)
        case .dogwood:
            trunk(c, TW, TH, color: 0x4E3426)
            roundCrown(c, R, TH, Color(hex: 0xE9D3DC), Color(hex: 0xF2E2E8), Color(hex: 0xFAF1F4))
            dots(c, R, TH, Color(hex: 0xD47FA0), size: 0.06)
        case .redwood:
            drawRedwood(c, R, TH, TW)
        case .bamboo:
            drawBamboo(c, R, TH, TW)
        }
    }

    // MARK: Species parts

    private static func trunk(_ c: GraphicsContext, _ TW: CGFloat, _ TH: CGFloat, color: UInt32 = 0x6B4220) {
        c.fill(Path(roundedRect: CGRect(x: -TW / 2, y: -TH, width: TW, height: TH + 1), cornerRadius: TW * 0.35),
               with: .color(Color(hex: color)))
        c.fill(Path(roundedRect: CGRect(x: -TW * 0.12, y: -TH, width: TW * 0.28, height: TH), cornerRadius: TW * 0.12),
               with: .color(Color(hex: 0x8A5C30).opacity(0.5)))
    }

    /// The oak's irregular canopy of overlapping circles, in any three colours.
    private static func roundCrown(_ c: GraphicsContext, _ R: CGFloat, _ TH: CGFloat, _ c1: Color, _ c2: Color, _ c3: Color) {
        c.fill(circle(0, -TH - R * 0.55, R), with: .color(c1))
        c.fill(circle(-R * 0.80, -TH - R * 0.25, R * 0.82), with: .color(c1))
        c.fill(circle(R * 0.75, -TH - R * 0.22, R * 0.78), with: .color(c1))
        c.fill(circle(-R * 0.42, -TH - R * 1.10, R * 0.74), with: .color(c2))
        c.fill(circle(R * 0.38, -TH - R * 1.08, R * 0.70), with: .color(c2))
        c.fill(circle(0, -TH - R * 1.32, R * 0.58), with: .color(c3))
        c.fill(circle(-R * 0.18, -TH - R * 0.75, R * 0.65), with: .color(c3))
        var hi = c
        hi.translateBy(x: -R * 0.28, y: -TH - R * 1.15)
        hi.rotate(by: .degrees(-30))
        hi.fill(ellipse(0, 0, R * 0.24, R * 0.17), with: .color(.white.opacity(0.12)))
    }

    /// Blossoms or fruit scattered over a round crown.
    private static func dots(_ c: GraphicsContext, _ R: CGFloat, _ TH: CGFloat, _ color: Color, size: CGFloat) {
        let spots: [(CGFloat, CGFloat)] = [
            (-0.75, -0.35), (0.55, -0.3), (-0.25, -1.25), (0.35, -1.1), (-0.95, 0.05),
            (0.85, 0.05), (0.05, -0.6), (-0.5, -0.85), (0.7, -0.75),
        ]
        for (dx, dy) in spots {
            c.fill(circle(dx * R, -TH - R * 0.55 + dy * R * 0.9, R * size), with: .color(color))
        }
    }

    private static func polygon(_ pts: [CGPoint]) -> Path {
        var p = Path()
        p.addLines(pts)
        p.closeSubpath()
        return p
    }

    private static func drawPine(_ c: GraphicsContext, _ R: CGFloat, _ TH: CGFloat, _ TW: CGFloat) {
        trunk(c, TW * 0.9, TH * 0.9, color: 0x5B3A1E)
        let tiers: [(half: CGFloat, base: CGFloat, height: CGFloat, color: UInt32)] = [
            (1.0, -TH * 0.6, 1.25, 0x1F5D3A),
            (0.8, -TH * 0.6 - R * 0.75, 1.15, 0x2A7246),
            (0.58, -TH * 0.6 - R * 1.45, 1.05, 0x3A8A55),
        ]
        for t in tiers {
            c.fill(polygon([
                CGPoint(x: -t.half * R, y: t.base),
                CGPoint(x: t.half * R, y: t.base),
                CGPoint(x: 0, y: t.base - t.height * R),
            ]), with: .color(Color(hex: t.color)))
        }
        // Light edge on the left of each tier
        for t in tiers {
            c.fill(polygon([
                CGPoint(x: -t.half * R * 0.55, y: t.base - t.height * R * 0.25),
                CGPoint(x: -t.half * R * 0.15, y: t.base - t.height * R * 0.25),
                CGPoint(x: 0, y: t.base - t.height * R * 0.9),
            ]), with: .color(Color.white.opacity(0.08)))
        }
    }

    private static func drawBirch(_ c: GraphicsContext, _ R: CGFloat, _ TH: CGFloat, _ TW: CGFloat) {
        let height = TH * 2.2
        let crownBase = -TH * 1.6
        let leaves: [(CGFloat, CGFloat, CGFloat, UInt32)] = [
            (-0.6, -0.55, 0.55, 0x9CCB5B), (0.55, -0.6, 0.5, 0x9CCB5B), (0.0, -0.4, 0.5, 0xB5DA72),
            (0.0, -1.1, 0.58, 0xB5DA72), (-0.4, -1.45, 0.45, 0xC9E58C), (0.4, -1.4, 0.42, 0xC9E58C),
            (0.0, -1.75, 0.38, 0xD6EDA0),
        ]
        c.fill(Path(roundedRect: CGRect(x: -TW * 0.4, y: -height, width: TW * 0.8, height: height + 1), cornerRadius: TW * 0.3),
               with: .color(Color(hex: 0xEDE7DC)))
        for f in [0.25, 0.45, 0.68, 0.85] as [CGFloat] {
            c.fill(Path(CGRect(x: -TW * 0.4, y: -height * f, width: TW * 0.45, height: max(1, TW * 0.18))),
                   with: .color(Color(hex: 0x3A3A3A).opacity(0.8)))
        }
        for (dx, dy, r, color) in leaves {
            c.fill(circle(dx * R, crownBase + dy * R, r * R), with: .color(Color(hex: color)))
        }
    }

    private static func drawCypress(_ c: GraphicsContext, _ R: CGFloat, _ TH: CGFloat, _ TW: CGFloat) {
        trunk(c, TW * 0.8, TH * 0.6, color: 0x5B3A1E)
        let cy = -TH * 0.45 - R * 1.4
        c.fill(ellipse(0, cy, R * 0.58, R * 1.45), with: .color(Color(hex: 0x1E4E45)))
        c.fill(ellipse(-R * 0.12, cy - R * 0.1, R * 0.3, R * 1.15), with: .color(Color(hex: 0x2B6658)))
        c.fill(ellipse(-R * 0.18, cy - R * 0.5, R * 0.1, R * 0.5), with: .color(Color.white.opacity(0.08)))
    }

    private static func drawWillow(_ c: GraphicsContext, _ R: CGFloat, _ TH: CGFloat, _ TW: CGFloat) {
        trunk(c, TW * 1.1, TH, color: 0x5B3A1E)
        c.fill(ellipse(0, -TH - R * 0.95, R * 1.25, R * 0.85), with: .color(Color(hex: 0x6E9A3E)))
        for i in -4...4 {
            let x = CGFloat(i) * R * 0.27
            let length = R * 1.15 - abs(CGFloat(i)) * R * 0.1
            let top = -TH - R * 0.75
            c.fill(Path(roundedRect: CGRect(x: x - R * 0.08, y: top, width: R * 0.16, height: length), cornerRadius: R * 0.08),
                   with: .color(Color(hex: i % 2 == 0 ? 0x8FBD55 : 0x7DAA4A)))
        }
        c.fill(ellipse(-R * 0.35, -TH - R * 1.35, R * 0.45, R * 0.22), with: .color(Color.white.opacity(0.10)))
    }

    private static func drawPalm(_ c: GraphicsContext, _ R: CGFloat, _ TH: CGFloat, _ TW: CGFloat) {
        let top = CGPoint(x: R * 0.35, y: -TH - R * 1.5)
        var stem = Path()
        stem.move(to: .zero)
        stem.addQuadCurve(to: top, control: CGPoint(x: R * 0.45, y: -TH * 0.6))
        c.stroke(stem, with: .color(Color(hex: 0xA57C52)), style: StrokeStyle(lineWidth: TW * 0.95, lineCap: .round))
        c.stroke(stem, with: .color(Color(hex: 0x8C6644)), style: StrokeStyle(lineWidth: TW * 0.95, lineCap: .butt, dash: [1.2, TW * 0.9]))
        let angles: [Double] = [-165, -135, -105, -75, -45, -15, 12]
        for (i, a) in angles.enumerated() {
            var f = c
            f.translateBy(x: top.x, y: top.y)
            f.rotate(by: .degrees(a))
            f.fill(ellipse(R * 0.75, 0, R * 0.75, R * 0.2), with: .color(Color(hex: i % 2 == 0 ? 0x3F9A4E : 0x52B060)))
        }
        for (dx, dy) in [(-0.12, 0.12), (0.1, 0.16), (0.0, 0.28)] as [(CGFloat, CGFloat)] {
            c.fill(circle(top.x + dx * R, top.y + dy * R, R * 0.1), with: .color(Color(hex: 0x6B4A2B)))
        }
    }

    private static func drawBaobab(_ c: GraphicsContext, _ R: CGFloat, _ TH: CGFloat, _ TW: CGFloat) {
        let height = TH * 2.2
        c.fill(polygon([
            CGPoint(x: -TW * 1.3, y: 1), CGPoint(x: TW * 1.3, y: 1),
            CGPoint(x: TW * 0.8, y: -height), CGPoint(x: -TW * 0.8, y: -height),
        ]), with: .color(Color(hex: 0x8D6A4F)))
        c.fill(polygon([
            CGPoint(x: -TW * 0.5, y: 0), CGPoint(x: -TW * 0.15, y: 0),
            CGPoint(x: -TW * 0.1, y: -height), CGPoint(x: -TW * 0.4, y: -height),
        ]), with: .color(Color.white.opacity(0.08)))
        for side in [-1.0, 1.0] as [CGFloat] {
            var branch = Path()
            branch.move(to: CGPoint(x: side * TW * 0.5, y: -height + 1))
            branch.addLine(to: CGPoint(x: side * R * 0.7, y: -height - R * 0.45))
            c.stroke(branch, with: .color(Color(hex: 0x7A5A42)), style: StrokeStyle(lineWidth: TW * 0.45, lineCap: .round))
        }
        let y0 = -height - R * 0.6
        c.fill(ellipse(-R * 0.6, y0, R * 0.7, R * 0.3), with: .color(Color(hex: 0x5E8C3A)))
        c.fill(ellipse(R * 0.6, y0, R * 0.7, R * 0.3), with: .color(Color(hex: 0x5E8C3A)))
        c.fill(ellipse(0, y0 - R * 0.22, R * 0.85, R * 0.34), with: .color(Color(hex: 0x6E9E45)))
    }

    private static func drawRedwood(_ c: GraphicsContext, _ R: CGFloat, _ TH: CGFloat, _ TW: CGFloat) {
        let trunkHeight = TH * 1.8
        c.fill(polygon([
            CGPoint(x: -TW * 0.7, y: 1), CGPoint(x: TW * 0.7, y: 1),
            CGPoint(x: TW * 0.3, y: -trunkHeight), CGPoint(x: -TW * 0.3, y: -trunkHeight),
        ]), with: .color(Color(hex: 0x8B3A2B)))
        let tiers: [(half: CGFloat, base: CGFloat, color: UInt32)] = [
            (0.75, -TH * 1.2, 0x1E4D36),
            (0.6, -TH * 1.2 - R * 0.7, 0x23573C),
            (0.42, -TH * 1.2 - R * 1.4, 0x2E6A4A),
        ]
        for t in tiers {
            c.fill(polygon([
                CGPoint(x: -t.half * R, y: t.base),
                CGPoint(x: t.half * R, y: t.base),
                CGPoint(x: 0, y: t.base - R * 0.9),
            ]), with: .color(Color(hex: t.color)))
        }
    }

    private static func drawBamboo(_ c: GraphicsContext, _ R: CGFloat, _ TH: CGFloat, _ TW: CGFloat) {
        let stalks: [(x: CGFloat, height: CGFloat, color: UInt32)] = [
            (-0.38, 2.4, 0x6A9A38), (0.0, 3.0, 0x7FB045), (0.38, 2.1, 0x6A9A38),
        ]
        for s in stalks {
            let x = s.x * R, h = s.height * R, w = TW * 0.7
            c.fill(Path(roundedRect: CGRect(x: x - w / 2, y: -h, width: w, height: h + 1), cornerRadius: w * 0.4),
                   with: .color(Color(hex: s.color)))
            var y: CGFloat = -R * 0.45
            while y > -h + R * 0.2 {
                c.fill(Path(CGRect(x: x - w / 2, y: y, width: w, height: max(1, w * 0.15))),
                       with: .color(Color(hex: 0x4E7A28)))
                y -= R * 0.5
            }
            for (angle, dx) in [(-35.0, -1.0), (30.0, 1.0)] as [(Double, CGFloat)] {
                var leaf = c
                leaf.translateBy(x: x + dx * w * 0.3, y: -h + R * 0.25)
                leaf.rotate(by: .degrees(angle + (dx < 0 ? 180 : 0)))
                leaf.fill(ellipse(R * 0.32, 0, R * 0.32, R * 0.08), with: .color(Color(hex: 0x8FC25A)))
            }
        }
    }

    /// Bare skeleton for an abandoned session.
    static func drawDead(_ ctx: GraphicsContext, at p: CGPoint, seed: Int64) {
        var c = ctx
        c.translateBy(x: p.x, y: p.y)
        let lean = CGFloat(sr(seed, 7) - 3) * 0.8
        let bark = Color(hex: 0x3A2010)

        c.fill(ellipse(5, 3, 9, 3.5), with: .color(.black.opacity(0.15)))

        func line(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ w: CGFloat) {
            var path = Path()
            path.move(to: CGPoint(x: x1, y: y1))
            path.addLine(to: CGPoint(x: x2, y: y2))
            c.stroke(path, with: .color(bark), style: StrokeStyle(lineWidth: w, lineCap: .round))
        }
        let a = lean * 0.55, b = lean * 0.80
        line(0, 0, lean, -38, 4.5)
        line(a, -22, a - 13, -34, 3)
        line(a, -22, a + 11, -32, 3)
        line(b, -31, b - 8, -42, 2)
        line(b, -31, b + 7, -40, 2)
        line(a - 13, -34, a - 16, -40, 1.5)
        line(a + 11, -32, a + 14, -38, 1.5)
    }

    static func drawSprout(_ ctx: GraphicsContext, at p: CGPoint) {
        var c = ctx
        c.translateBy(x: p.x, y: p.y)
        var stem = Path()
        stem.move(to: CGPoint(x: 0, y: 2))
        stem.addCurve(to: CGPoint(x: 0, y: -24), control1: CGPoint(x: 0, y: -8), control2: CGPoint(x: 0, y: -16))
        c.stroke(stem, with: .color(Color(hex: 0x5F8F2F)), style: StrokeStyle(lineWidth: 3, lineCap: .round))

        var left = Path()
        left.move(to: CGPoint(x: 0, y: -17))
        left.addCurve(to: CGPoint(x: -23, y: -21), control1: CGPoint(x: -5, y: -28), control2: CGPoint(x: -19, y: -29))
        left.addCurve(to: CGPoint(x: 0, y: -17), control1: CGPoint(x: -15, y: -14), control2: CGPoint(x: -6, y: -14))
        c.fill(left, with: .color(Color(hex: 0x79BD4A)))

        var right = Path()
        right.move(to: CGPoint(x: 0, y: -21))
        right.addCurve(to: CGPoint(x: 23, y: -25), control1: CGPoint(x: 5, y: -32), control2: CGPoint(x: 19, y: -33))
        right.addCurve(to: CGPoint(x: 0, y: -21), control1: CGPoint(x: 15, y: -18), control2: CGPoint(x: 6, y: -18))
        c.fill(right, with: .color(Color(hex: 0x94D35E)))
    }
}

/// A single tree as a view. The canvas is 100 × 110 with the base at (50, 100),
/// so callers can scale it with `anchor: TreeGlyph.baseAnchor`.
struct TreeGlyph: View {
    enum Kind: Equatable { case tree(TreeSpecies, minutes: Int, sizeMinutes: Int?), dead(seed: Int64), sprout }

    let kind: Kind
    static let size = CGSize(width: 100, height: 110)
    static let base = CGPoint(x: 50, y: 100)
    static let baseAnchor = UnitPoint(x: 0.5, y: 100.0 / 110.0)

    var body: some View {
        Canvas { ctx, _ in
            switch kind {
            case let .tree(species, minutes, sizeMinutes):
                TreeArt.drawTree(ctx, at: Self.base, species: species, minutes: minutes, sizeMinutes: sizeMinutes)
            case let .dead(seed):
                TreeArt.drawDead(ctx, at: Self.base, seed: seed)
            case .sprout:
                TreeArt.drawSprout(ctx, at: Self.base)
            }
        }
        .frame(width: Self.size.width, height: Self.size.height)
    }
}

/// Small tree thumbnail for rows and popups.
struct TreeThumb: View {
    let tree: Tree
    var height: CGFloat = 44

    var body: some View {
        TreeGlyph(kind: tree.isDead ? .dead(seed: tree.id) : .tree(tree.treeSpecies, minutes: tree.minutes, sizeMinutes: nil))
            .scaleEffect(height / 80, anchor: TreeGlyph.baseAnchor)
            // The glyph's base sits 10pt above its bottom edge; nudge it down to the frame's floor.
            .offset(y: 8)
            .frame(width: height * 0.82, height: height, alignment: .bottom)
    }
}
