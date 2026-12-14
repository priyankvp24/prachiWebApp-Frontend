import SwiftUI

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

    /// Oak whose crown colour follows `minutes`; `sizeMinutes` fixes the geometry
    /// (the dial draws a full-size oak and scales it as the session grows).
    static func drawOak(_ ctx: GraphicsContext, at p: CGPoint, minutes: Int, sizeMinutes: Int? = nil, shadow: Bool = true) {
        var c = ctx
        c.translateBy(x: p.x, y: p.y)
        let sc = oakScale(minutes: sizeMinutes ?? minutes)
        let R = 18 * sc, TH = 10 * sc, TW = 5.5 * sc
        let (c1, c2, c3) = oakPalette(minutes: minutes)

        if shadow {
            c.fill(ellipse(R * 0.35, R * 0.22, R * 0.88, R * 0.34), with: .color(.black.opacity(0.22)))
        }
        c.fill(Path(roundedRect: CGRect(x: -TW / 2, y: -TH, width: TW, height: TH + 1), cornerRadius: TW * 0.35),
               with: .color(Color(hex: 0x6B4220)))
        c.fill(Path(roundedRect: CGRect(x: -TW * 0.12, y: -TH, width: TW * 0.28, height: TH), cornerRadius: TW * 0.12),
               with: .color(Color(hex: 0x8A5C30).opacity(0.5)))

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
    enum Kind: Equatable { case oak(minutes: Int, sizeMinutes: Int?), dead(seed: Int64), sprout }

    let kind: Kind
    static let size = CGSize(width: 100, height: 110)
    static let base = CGPoint(x: 50, y: 100)
    static let baseAnchor = UnitPoint(x: 0.5, y: 100.0 / 110.0)

    var body: some View {
        Canvas { ctx, _ in
            switch kind {
            case let .oak(minutes, sizeMinutes):
                TreeArt.drawOak(ctx, at: Self.base, minutes: minutes, sizeMinutes: sizeMinutes)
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
        TreeGlyph(kind: tree.isDead ? .dead(seed: tree.id) : .oak(minutes: tree.minutes, sizeMinutes: nil))
            .scaleEffect(height / 80, anchor: TreeGlyph.baseAnchor)
            // The glyph's base sits 10pt above its bottom edge; nudge it down to the frame's floor.
            .offset(y: 8)
            .frame(width: height * 0.82, height: height, alignment: .bottom)
    }
}
