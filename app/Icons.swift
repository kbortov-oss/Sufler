import SwiftUI

/// Icons: 16 pt, 1.5 stroke, square caps. Drawn as paths, not SF Symbols, to match the design.
enum Glyph {
    case close, collapse, expand, stop, back, chevron, search, error, warning, square

    /// Side of the box the icon is drawn in.
    var box: CGFloat {
        switch self {
        case .chevron: 12
        case .error: 20
        default: 16
        }
    }
    var line: CGFloat { self == .error ? 1.875 : 1.5 }

    func path() -> Path {
        var p = Path()
        func seg(_ pts: [CGPoint]) { p.move(to: pts[0]); pts.dropFirst().forEach { p.addLine(to: $0) } }
        typealias P = CGPoint
        switch self {
        case .close:
            seg([P(x: 4, y: 4), P(x: 12, y: 12)]); seg([P(x: 12, y: 4), P(x: 4, y: 12)])
        case .collapse:
            seg([P(x: 6, y: 14), P(x: 6, y: 10), P(x: 2, y: 10)]); seg([P(x: 6, y: 10), P(x: 2, y: 14)])
            seg([P(x: 10, y: 2), P(x: 10, y: 6), P(x: 14, y: 6)]); seg([P(x: 10, y: 6), P(x: 14, y: 2)])
        case .expand:
            seg([P(x: 2, y: 10), P(x: 2, y: 14), P(x: 6, y: 14)]); seg([P(x: 2, y: 14), P(x: 6, y: 10)])
            seg([P(x: 10, y: 2), P(x: 14, y: 2), P(x: 14, y: 6)]); seg([P(x: 14, y: 2), P(x: 10, y: 6)])
        case .stop:
            p.addRect(CGRect(x: 4, y: 4, width: 8, height: 8))
        case .back:
            seg([P(x: 10, y: 3), P(x: 5, y: 8), P(x: 10, y: 13)])
        case .chevron:
            seg([P(x: 4.5, y: 2.25), P(x: 8.25, y: 6), P(x: 4.5, y: 9.75)])
        case .search:
            p.addEllipse(in: CGRect(x: 2.5, y: 2.5, width: 9, height: 9)); seg([P(x: 11, y: 11), P(x: 14.5, y: 14.5)])
        case .error:
            p.addEllipse(in: CGRect(x: 1.875, y: 1.875, width: 16.25, height: 16.25))
            seg([P(x: 6.875, y: 6.875), P(x: 13.125, y: 13.125)]); seg([P(x: 13.125, y: 6.875), P(x: 6.875, y: 13.125)])
        case .warning:
            seg([P(x: 8, y: 1.75), P(x: 15, y: 14.25), P(x: 1, y: 14.25), P(x: 8, y: 1.75)])
            seg([P(x: 8, y: 6), P(x: 8, y: 9.5)]); seg([P(x: 8, y: 11.5), P(x: 8, y: 12.25)])
        case .square:
            p.addRect(CGRect(x: 3.5, y: 3.5, width: 9, height: 9))
        }
        return p
    }
}

struct Icon: View {
    let glyph: Glyph
    var color: Color
    var body: some View {
        Canvas { g, _ in
            let path = glyph.path()
            if glyph == .stop { g.fill(path, with: .color(color)) }
            g.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: glyph.line, lineCap: .square, lineJoin: .miter))
        }
        .frame(width: glyph.box, height: glyph.box)
        .accessibilityHidden(true)
    }
}

/// The "recording" dot.
struct RecDot: View {
    @Environment(\.palette) private var p
    var body: some View { Circle().fill(p.fg).frame(width: 8, height: 8).accessibilityLabel(S.recording) }
}
