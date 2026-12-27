import SwiftUI

/// The main figure of the screen: the only place for the accent colour.
/// `calm`: an error already uses the accent, so the figure goes without a fill.
struct HeroView: View {
    let amount: Amount
    var calm = false
    @Environment(\.palette) private var p

    var body: some View {
        let ink = calm ? p.fg : p.heroFg
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(amount.value).style(.hero).lineLimit(1).fixedSize()
                if !amount.unit.isEmpty { Text(amount.unit).style(.figureM).fixedSize() }
            }
            if !amount.caption.isEmpty { Text(amount.caption).style(.label).fixedSize(horizontal: false, vertical: true) }
        }
        .foregroundStyle(ink)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 14)
        .background(calm ? p.surface : p.heroBg)
        .overlay { if calm { Rectangle().strokeBorder(p.line) } }
    }
}

/// Secondary figures: cells side by side sharing a 1 px border.
struct Cells: View {
    let figures: [Figure]
    @Environment(\.palette) private var p
    var body: some View {
        HStack(spacing: -1) {
            ForEach(Array(figures.enumerated()), id: \.offset) { _, f in
                VStack(alignment: .leading, spacing: 2) {
                    Text(f.value).style(.figureL).foregroundStyle(p.fg).lineLimit(1)
                    Text(Amount.label(f)).style(.label).foregroundStyle(p.fgMute).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(12)
                .padding(1).background(p.surface).overlay { Rectangle().strokeBorder(p.line) }
            }
        }
    }
}

/// Bars by month: the highest one is emphasised.
struct Months: View {
    let months: [Month]
    var big = true
    @Environment(\.palette) private var p

    var body: some View {
        let top = max(months.map(\.amount).max() ?? 1, 0.1)
        HStack(alignment: .bottom, spacing: big ? 8 : 6) {
            ForEach(Array(months.enumerated()), id: \.offset) { _, m in
                let lead = m.amount >= top
                VStack(alignment: big ? .leading : .center, spacing: big ? 4 : 3) {
                    if big { Text(m.value).style(.figureS).foregroundStyle(lead ? p.fg : p.fgSoft) }
                    Rectangle().fill(lead ? p.fgSoft : p.bar)
                        .frame(width: big ? nil : 28, height: max(2, (big ? 48 : 22) * m.amount / top))
                        .frame(maxWidth: big ? .infinity : nil)
                    Text(m.label).style(.label).foregroundStyle(p.fgMute)
                }
                .frame(maxWidth: big ? .infinity : nil, alignment: .leading)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// A small card under the agent hint, two per row.
struct SmallCard: View {
    let hint: Hint
    @Environment(\.palette) private var p

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(hint.heading).style(.kicker).foregroundStyle(p.fgSoft).lineLimit(1)
            ForEach(Array(hint.figures.prefix(2).enumerated()), id: \.offset) { i, f in
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(f.value).style(i == 0 ? .figureL : .figureS).foregroundStyle(p.fg)
                    Text(i == 0 && !f.unit.isEmpty ? f.unit : Amount.label(f)).style(.label).foregroundStyle(p.fgMute)
                }.lineLimit(1)
            }
            if hint.months.contains(where: { $0.amount > 0 }) { Months(months: hint.months, big: false) }
            if !hint.text.isEmpty {
                Text(hint.text).style(.small).foregroundStyle(p.fgSoft).lineLimit(3).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(.horizontal, 12).padding(.top, 12).padding(.bottom, 14)
        .padding(1).background(p.surface).overlay { Rectangle().strokeBorder(p.line) }
    }
}

/// Live wave: the other side above the axis, the user below. New bars appear on the right.
struct Waves: View {
    let theirs: [Float], mine: [Float]
    var big = true
    var silent = false        // the other side is not heard: its wave is nearly transparent
    @Environment(\.palette) private var p

    var body: some View {
        let bar: CGFloat = big ? 3 : 2, half: CGFloat = big ? 55 : 11
        Canvas { g, size in
            let count = Int((size.width + bar) / (bar * 2))
            func draw(_ levels: [Float], up: Bool, _ color: Color) {
                for (i, v) in levels.suffix(count).enumerated() {
                    let h = max(1, (min(1, CGFloat(v.squareRoot()) * 2.3) * half).rounded())
                    let x = CGFloat(i + count - min(levels.count, count)) * bar * 2
                    g.fill(Path(CGRect(x: x, y: up ? half - h : half + 1, width: bar, height: h)), with: .color(color))
                }
            }
            g.fill(Path(CGRect(x: 0, y: half, width: size.width, height: 1)), with: .color(p.line))
            draw(theirs, up: true, p.they.opacity(silent ? 0.12 : 1))
            draw(mine, up: false, p.me)
        }
        .frame(height: half * 2 + 1)
        .accessibilityLabel(S.wavesLabel)
    }
}

/// Legend under the wave: which colour is whose.
struct Legend: View {
    let they: String, me: String
    @Environment(\.palette) private var p
    var body: some View {
        HStack(spacing: 16) {
            swatch(p.they, they)
            swatch(p.me, me)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
    private func swatch(_ color: Color, _ text: String) -> some View {
        HStack(spacing: 6) { Rectangle().fill(color).frame(width: 8, height: 8); Text(text).style(.label).foregroundStyle(p.fgMute).lineLimit(1) }
    }
}

/// A dialogue line: the last one larger and brighter. The THEM/ME label repeats the colour.
struct LineView: View {
    let line: Line
    let last: Bool
    @Environment(\.palette) private var p
    var body: some View {
        let mine = line.mine
        HStack(alignment: .top, spacing: 10) {
            Rectangle().fill(mine ? p.me : p.they).frame(width: 2).opacity(last ? 1 : 0.6)
            Text(mine ? S.me : S.them).style(.label).foregroundStyle(p.fgSoft).frame(width: 38, alignment: .leading)
                .padding(.top, last ? 3 : 2.5)
            Text(line.text).style(last ? .lineLast : .body).foregroundStyle(last ? p.fg : p.fgSoft)
                .frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .ignore).accessibilityLabel("\(mine ? S.youSpoken : S.themSpoken): \(line.text)")
    }
}

/// Dialogue: the latest lines stick to the bottom; older ones slide off the top.
struct Dialogue: View {
    let lines: [Line]
    var body: some View {
        let tail = Array(lines.suffix(12))
        GeometryReader { g in
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Spacer(minLength: 0)
                    ForEach(tail) { LineView(line: $0, last: $0.id == tail.last?.id).id($0.id) }
                }
                .frame(maxWidth: .infinity, minHeight: g.size.height, alignment: .bottomLeading)
            }
            .scrollIndicators(.never).defaultScrollAnchor(.bottom).scrollDisabled(true)
        }
        .frame(maxHeight: .infinity)
    }
}
