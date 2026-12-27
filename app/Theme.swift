import AppKit
import SwiftUI

/// Two themes: "Paper" from sunrise to sunset, "Night" after.
/// Corners inside the window are square, only the window is rounded. One accent colour per screen.
enum Mode: String { case night, paper }

/// Base colours.
enum Ink {
    static let paper = Color(hex: 0xEEEBE5)
    static let paperLine = Color(hex: 0xD6D0C7)
    static let stone = Color(hex: 0xA39C94)
    static let graphite = Color(hex: 0x4A4642)
    static let ink = Color(hex: 0x121110)
    static let signal = Color(hex: 0xF2551E)      // the one accent by day
    static let peach = Color(hex: 0xF79A6E)       // the accent by night
    static let deepTeal = Color(hex: 0x0F3B45)
    static let teal = Color(hex: 0x2E6E7A)
    static let sand = Color(hex: 0xC9BFA8)
}

/// Colour roles used by the views.
struct Palette {
    let mode: Mode
    let bg, surface, fg, fgSoft, fgMute, line, lineStrong, bar: Color
    let they, me, glow1, glow2: Color
    let heroBg, heroFg, errorBg, errorFg, warnBg, warnFg: Color
    let primaryBg, primaryFg, primaryHover, primaryPress: Color
    let shade: Double                              // hover fill of secondary buttons and rows

    static let night = Palette(
        mode: .night, bg: Ink.ink, surface: Ink.ink, fg: Ink.paper, fgSoft: Ink.paper.opacity(0.72), fgMute: Ink.stone,
        line: Ink.paper.opacity(0.12), lineStrong: Ink.paper.opacity(0.3), bar: Ink.paper.opacity(0.3),
        they: Ink.teal, me: Ink.sand, glow1: Ink.deepTeal, glow2: Ink.teal,
        heroBg: Ink.deepTeal, heroFg: Ink.peach, errorBg: Ink.peach, errorFg: Ink.ink, warnBg: Ink.paper, warnFg: Ink.ink,
        primaryBg: Ink.paper, primaryFg: Ink.ink, primaryHover: Ink.sand, primaryPress: Ink.stone, shade: 0.12)

    static let paper = Palette(
        mode: .paper, bg: Ink.paper, surface: Ink.paper, fg: Ink.ink, fgSoft: Ink.graphite, fgMute: Ink.graphite.opacity(0.85),
        line: Ink.paperLine, lineStrong: Ink.ink.opacity(0.3), bar: Ink.ink.opacity(0.22),
        they: Ink.teal, me: Ink.graphite, glow1: Ink.sand.opacity(0.35), glow2: Ink.paper,
        heroBg: Ink.signal, heroFg: Ink.ink, errorBg: Ink.signal, errorFg: Ink.ink, warnBg: Ink.ink, warnFg: Ink.paper,
        primaryBg: Ink.ink, primaryFg: Ink.paper, primaryHover: Ink.graphite, primaryPress: Ink.deepTeal, shade: 0.07)

    static func of(_ mode: Mode) -> Palette { mode == .night ? night : paper }
}

private struct PaletteKey: EnvironmentKey { static let defaultValue = Palette.night }
extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

/// Text styles: family, size, weight, line height, tracking.
struct TextStyle {
    let family: Fonts.Family, size: CGFloat, weight: CGFloat, leading: CGFloat, tracking: CGFloat, caps: Bool

    static let wordmark = TextStyle(family: .exo, size: 15, weight: 600, leading: 1.2, tracking: 0.02, caps: true)
    static let title = TextStyle(family: .exo, size: 22, weight: 600, leading: 1.1, tracking: 0.02, caps: true)
    static let kicker = TextStyle(family: .exo, size: 12, weight: 600, leading: 1.3, tracking: 0.02, caps: true)
    static let body = TextStyle(family: .golos, size: 14, weight: 400, leading: 1.4, tracking: 0, caps: false)
    static let button = TextStyle(family: .golos, size: 14, weight: 500, leading: 1.2, tracking: 0, caps: false)
    static let small = TextStyle(family: .golos, size: 12, weight: 400, leading: 1.35, tracking: 0, caps: false)
    static let hint = TextStyle(family: .golos, size: 17, weight: 500, leading: 1.4, tracking: 0, caps: false)
    static let lineLast = TextStyle(family: .golos, size: 15, weight: 500, leading: 1.35, tracking: 0, caps: false)
    static let label = TextStyle(family: .mono, size: 11, weight: 400, leading: 1.3, tracking: 0, caps: false)
    static let figureS = TextStyle(family: .mono, size: 13, weight: 500, leading: 1.4, tracking: 0, caps: false)
    static let figureM = TextStyle(family: .mono, size: 20, weight: 500, leading: 1.2, tracking: 0, caps: false)
    static let figureL = TextStyle(family: .mono, size: 28, weight: 500, leading: 1.1, tracking: -0.01, caps: false)
    static let hero = TextStyle(family: .mono, size: 56, weight: 500, leading: 1.0, tracking: -0.02, caps: false)

    var font: Font { Fonts.font(family, size, weight) }
    var nsFont: NSFont { Fonts.nsFont(family, size, weight) }
    /// Difference between the designed line height and the font's natural line height.
    var extra: CGFloat { size * leading - nsFont.lineHeight }
}

extension NSFont {
    var lineHeight: CGFloat { (ascender - descender + leading).rounded() }   // this is how AppKit text layout measures it
}

extension View {
    /// A text style in one call: font, tracking and line height
    /// (half of the extra space above and half below, like design tools lay it out).
    func style(_ s: TextStyle) -> some View {
        font(s.font).tracking(s.size * s.tracking).lineSpacing(max(0, s.extra)).padding(.vertical, s.extra / 2)
            .textCase(s.caps ? .uppercase : nil)
    }
}

enum Theme {
    /// Numbers with an optional sign, separators and a percent sign.
    private static let numbers = try! NSRegularExpression(pattern: #"(?<![\p{L}\d.,])[+\-−]?\d(?:[\d\u00A0 ]*\d)?(?:[.,]\d+)*(?:\s?%)?"#)

    /// Numbers inside a hint are set in the mono face and brighter: the eye finds them first.
    static func lit(_ text: String, _ p: Palette, size: CGFloat = 17) -> AttributedString {
        var out = AttributedString(text)
        for m in numbers.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let r = Range(m.range, in: text), let a = Range(r, in: out) else { continue }
            out[a].foregroundColor = p.fg
            out[a].font = Fonts.font(.mono, size, 500)
        }
        return out
    }
}
