import SwiftUI
import UIKit

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

/// Design tokens carried over from the web app (App.css).
enum Theme {
    static let ink = Color(hex: 0xFBF1EE)
    static let ink2 = Color(hex: 0xFBF1EE, opacity: 0.72)
    static let ink3 = Color(hex: 0xFBF1EE, opacity: 0.46)
    static let line = Color.white.opacity(0.10)
    static let glass = Color.white.opacity(0.06)

    static let rose = Color(hex: 0xF4A6C4)
    static let roseDeep = Color(hex: 0xE0709F)

    static let wine0 = Color(hex: 0x14020A)
    static let wine1 = Color(hex: 0x250510)
    static let wine2 = Color(hex: 0x4A0C22)

    static let leaf = Color(hex: 0xE3F7C4)
    static let gardenInk = Color(hex: 0x2C7F68)
    static let cream = Color(hex: 0xFFFBEF)

    /// Calm, long ease-out — no bounce.
    static let easeOut = Animation.timingCurve(0.22, 1, 0.36, 1, duration: 0.56)
}

extension Font {
    /// Stand-in for Fraunces: Apple's New York serif.
    static func display(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}

// MARK: - Backgrounds

struct WineBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.wine1, Theme.wine0], startPoint: .top, endPoint: .bottom)
            RadialGradient(
                colors: [Color(hex: 0x7A1434, opacity: 0.55), .clear],
                center: UnitPoint(x: 0.12, y: -0.08), startRadius: 0, endRadius: 560
            )
            RadialGradient(
                colors: [Color(hex: 0x540C2C, opacity: 0.45), .clear],
                center: UnitPoint(x: 1, y: 0), startRadius: 0, endRadius: 460
            )
        }
        .ignoresSafeArea()
    }
}

struct GardenBackground: View {
    var focusing: Bool

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x5CBF9E), Color(hex: 0x44A68A), Color(hex: 0x2F8A74)],
                startPoint: .top, endPoint: .bottom
            )
            LinearGradient(
                colors: [Color(hex: 0x3C9C80), Color(hex: 0x2C806B), Color(hex: 0x1F6656)],
                startPoint: .top, endPoint: .bottom
            )
            .opacity(focusing ? 1 : 0)
            RadialGradient(
                colors: [.white.opacity(focusing ? 0.08 : 0.14), .clear],
                center: UnitPoint(x: 0.5, y: -0.1), startRadius: 0, endRadius: 520
            )
        }
        .ignoresSafeArea()
        .animation(.easeOut(duration: 0.9), value: focusing)
    }
}

// MARK: - Shared text styles

struct Eyebrow: View {
    let text: String
    var color: Color = Theme.ink3

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .medium))
            .tracking(2)
            .foregroundStyle(color)
    }
}

/// "Title *accent*" headline used across pages.
struct PageTitle: View {
    let title: String
    let accent: String
    var size: CGFloat = 38

    var body: some View {
        (Text(title + " ").foregroundStyle(Theme.ink)
            + Text(accent).italic().foregroundStyle(Theme.rose))
            .font(.display(size, weight: .light))
            .tracking(-0.5)
    }
}

struct Card<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .background(Theme.glass, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(Theme.line, lineWidth: 1)
            )
    }
}

/// Staggered fade-up on first appearance (the web `.reveal` helper).
struct Reveal: ViewModifier {
    let index: Int
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 12)
            .onAppear {
                withAnimation(Theme.easeOut.delay(0.12 + Double(index) * 0.07)) { shown = true }
            }
    }
}

extension View {
    func reveal(_ index: Int) -> some View { modifier(Reveal(index: index)) }
}

// MARK: - Haptics

enum Haptics {
    static func tick() { UISelectionFeedbackGenerator().selectionChanged() }
    static func tap() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func soft() { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func warning() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
    static func error() { UINotificationFeedbackGenerator().notificationOccurred(.error) }
}

// MARK: - New York calendar (the web app buckets days in NYC time)

enum NYC {
    static let timeZone = TimeZone(identifier: "America/New_York") ?? .current

    static var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        return cal
    }

    static func startOfToday(_ now: Date = Date()) -> Date { calendar.startOfDay(for: now) }

    static func dayKey(_ date: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func minuteOfDay(_ date: Date) -> Int {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }
}
