import SwiftUI

/// Screens before the meeting: start, a group of topics, a card.

/// Start: title, search, "Frequent" as a 2×2 grid, "All topics" by group.
struct StartScreen: View {
    @ObservedObject var session: Session
    @Binding var query: String
    var searching: FocusState<Bool>.Binding
    let openGroup: (String) -> Void
    @Environment(\.palette) private var p

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(S.startTitle).style(.title).foregroundStyle(p.fg)
            SearchField(query: $query, focus: searching)
            if !query.isEmpty { Results(topics: Catalog.search(query, in: session.topics), pick: pick) }
            else if session.topics.isEmpty { NoCardsBox() }
            else {
                frequent
                groups
            }
        }
        .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func pick(_ t: Hint) { query = ""; session.show(t) }

    private var frequent: some View {
        let cards = Catalog.frequentTopics(session.topics)
        return VStack(alignment: .leading, spacing: 8) {
            Kicker(text: S.frequent)
            VStack(spacing: -1) {
                ForEach(0..<(cards.count + 1) / 2, id: \.self) { row in
                    HStack(spacing: -1) {
                        ForEach(cards[(row * 2)..<min(row * 2 + 2, cards.count)]) { SummaryCell(hint: $0, pick: pick) }
                    }
                }
            }
        }
    }

    private var groups: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(S.allTopics).style(.kicker)
                Text("\(session.topics.count)").style(.label)
            }.foregroundStyle(p.fgMute)
            ForEach(Catalog.groups(session.topics)) { g in GroupRow(group: g) { openGroup(g.name) } }
        }
    }
}

/// A topic summary on the start screen: name, figure, caption.
struct SummaryCell: View {
    let hint: Hint
    let pick: (Hint) -> Void
    @Environment(\.palette) private var p
    var body: some View {
        Button { pick(hint) } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(hint.heading).style(.kicker).foregroundStyle(p.fgSoft).lineLimit(1)
                if let f = hint.figures.first {
                    Text(f.value).style(.figureL).foregroundStyle(p.fg).lineLimit(1)
                    Text(Amount.label(f)).style(.label).foregroundStyle(p.fgMute).lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12).padding(.top, 12).padding(.bottom, 14)
            .padding(1).background(p.surface).overlay { Rectangle().strokeBorder(p.line) }
        }.buttonStyle(RowStyle())
    }
}

/// A group: name, count, the first topics in one line.
struct GroupRow: View {
    let group: Catalog.Group
    let open: () -> Void
    @Environment(\.palette) private var p
    var body: some View {
        Button(action: open) {
            HStack(spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(group.name).style(.button).foregroundStyle(p.fg)
                    Text("\(group.topics.count)").style(.label).foregroundStyle(p.fgMute)
                }.fixedSize()
                Text(group.topics.map(\.heading).joined(separator: ", ")).style(.small).foregroundStyle(p.fgSoft)
                    .lineLimit(1).truncationMode(.tail).frame(maxWidth: .infinity, alignment: .leading)
                Icon(glyph: .chevron, color: p.fgMute)
            }
            .padding(.horizontal, 8).padding(.vertical, 9)
            .overlay(alignment: .bottom) { Rectangle().fill(p.line).frame(height: 1) }
        }.buttonStyle(RowStyle()).accessibilityLabel(S.groupLabel(group.name, group.topics.count))
    }
}

/// A topic row: name, main figure, chevron.
struct TopicRow: View {
    let hint: Hint
    let pick: (Hint) -> Void
    @Environment(\.palette) private var p
    var body: some View {
        Button { pick(hint) } label: {
            HStack(spacing: 8) {
                Text(hint.heading).style(.body).foregroundStyle(p.fg).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                Text(hint.figures.first.map { [$0.value, $0.unit].filter { !$0.isEmpty }.joined(separator: " ") } ?? S.noData).style(.figureS).foregroundStyle(p.fgSoft)
                Icon(glyph: .chevron, color: p.fgMute)
            }
            .padding(.horizontal, 8).frame(height: 36)
            .overlay(alignment: .bottom) { Rectangle().fill(p.line).frame(height: 1) }
        }.buttonStyle(RowStyle())
    }
}

/// Search results.
struct Results: View {
    let topics: [Hint]
    let pick: (Hint) -> Void
    @Environment(\.palette) private var p
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if topics.isEmpty { Text(S.nothingFound).style(.small).foregroundStyle(p.fgMute).padding(.vertical, 8) }
            ForEach(topics.prefix(Catalog.searchLimit)) { TopicRow(hint: $0, pick: pick) }
        }
    }
}

/// Topics of one group as a list.
struct GroupScreen: View {
    let topics: [Hint]
    let pick: (Hint) -> Void
    var body: some View {
        ScrollView {
            VStack(spacing: 4) { ForEach(topics) { TopicRow(hint: $0, pick: pick) } }
                .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 16)
        }.scrollIndicators(.never)
    }
}

/// A card before the meeting: main figure, secondary figures, months, what it is made of.
struct CardScreen: View {
    let hint: Hint
    let topics: [Hint]
    let pick: (Hint) -> Void
    @Environment(\.palette) private var p

    var body: some View {
        let parts = Catalog.parts(of: hint, in: topics)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let a = hint.hero { HeroView(amount: a) }
                if hint.figures.count > 1 { Cells(figures: Array(hint.figures.dropFirst().prefix(2))) }
                if !hint.text.isEmpty {
                    Text(hint.text).style(.body).foregroundStyle(p.fgSoft).fixedSize(horizontal: false, vertical: true)
                }
                if hint.months.contains(where: { $0.amount > 0 }) {
                    VStack(alignment: .leading, spacing: 8) { Kicker(text: S.byMonth); Months(months: hint.months) }
                }
                if !parts.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Kicker(text: S.madeOf)
                        VStack(spacing: 4) { ForEach(parts) { TopicRow(hint: $0, pick: pick) } }
                    }
                }
            }
            .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 16)
        }.scrollIndicators(.never)
    }
}
