import SwiftUI

/// Screens during the meeting: "Listening", agent hint, card, compact view.
struct MeetingScreen: View {
    @ObservedObject var session: Session
    @Binding var query: String
    var searching: FocusState<Bool>.Binding
    let searchOpen: Bool
    let mic: String
    @Environment(\.palette) private var p

    private var calm: Bool { session.problem != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if session.compact { top.padding(.bottom, 16) }
            else if session.cue != nil || !session.facts.isEmpty {
                top
                if session.cue != nil, !session.facts.isEmpty { rule; cards; rule } else { rule }
                bottom
            } else { listening }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .animation(.spring(duration: 0.32, bounce: 0.12), value: session.cue?.id)
        .animation(.easeOut(duration: 0.2), value: session.facts.first?.id)
    }

    private var rule: some View { Rectangle().fill(p.line).frame(height: 1) }

    /// Top of the screen: notices, the agent hint or a card.
    private var top: some View {
        VStack(alignment: .leading, spacing: 10) {
            notices
            if searchOpen { search }
            if let cue = session.cue { CueBlock(hint: cue, calm: calm).id(cue.id).transition(.opacity) }
            else if let lead = session.facts.first { LeadBlock(hint: lead, calm: calm).id(lead.id).transition(.opacity) }
            if !session.agentOnline, session.cue == nil, !session.compact { AgentOffBox().padding(.top, 6) }
        }
        .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, session.compact ? 0 : 16)
    }

    /// Cards under the hint: the last two, side by side.
    private var cards: some View {
        HStack(spacing: -1) { ForEach(session.facts.prefix(2)) { SmallCard(hint: $0) } }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 16).padding(.vertical, 12)
    }

    /// The dialogue sticks to the bottom.
    private var bottom: some View {
        Dialogue(lines: session.lines)
            .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 16)
    }

    @ViewBuilder private var notices: some View {
        if !session.warning.isEmpty { WarnBox(text: session.warning) }
        if let problem = session.problem { ErrorBox(problem: problem, canFix: session.needsPermission) }
    }

    private var search: some View {
        VStack(alignment: .leading, spacing: 0) {
            SearchField(query: $query, focus: searching)
            if !query.isEmpty { Results(topics: Catalog.search(query, in: session.topics)) { query = ""; session.show($0) } }
        }
    }

    /// "Listening": status, the big wave with its legend, search, dialogue.
    private var listening: some View {
        VStack(alignment: .leading, spacing: 20) {
            if !session.warning.isEmpty { WarnBox(text: session.warning) }
            if let problem = session.problem { ErrorBox(problem: problem, canFix: session.needsPermission) }
            else {
                VStack(alignment: .leading, spacing: 6) {
                    Text(session.ready ? S.listening : S.preparing).style(.title).foregroundStyle(p.fg)
                    Text(session.ready ? S.listeningNote : S.preparingNote)
                        .style(.small).foregroundStyle(p.fgSoft).fixedSize(horizontal: false, vertical: true)
                }
            }
            VStack(alignment: .leading, spacing: 10) {
                Waves(theirs: session.theirWave, mine: session.myWave, silent: calm)
                Legend(they: calm ? S.theyNoSignal : S.theyAudio, me: S.meLegend(mic))
            }
            if !calm { search }
            if !session.agentOnline { AgentOffBox() }
            Dialogue(lines: session.lines)
        }
        .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 16)
    }
}

/// Agent hint: the question, the main figure, the answer.
struct CueBlock: View {
    let hint: Hint
    var calm = false
    @Environment(\.palette) private var p
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Kicker(text: hint.title.isEmpty ? S.hint : hint.title, tag: Config.shared.agentName.isEmpty ? S.agentDefault : Config.shared.agentName, color: p.fgSoft)
            if let f = hint.figures.first { HeroView(amount: Amount(f), calm: calm) }
            Text(Theme.lit(hint.text, p)).style(.hint).foregroundStyle(p.fgSoft)
                .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// A card during the meeting: topic, main figure, secondary figures, text.
struct LeadBlock: View {
    let hint: Hint
    var calm = false
    @Environment(\.palette) private var p
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Kicker(text: hint.heading, tag: S.card, color: p.fgSoft)
            if let a = hint.hero { HeroView(amount: a, calm: calm) }
            if hint.figures.count > 1 { Cells(figures: Array(hint.figures.dropFirst().prefix(2))) }
            if !hint.text.isEmpty {
                Text(hint.text).style(.small).foregroundStyle(p.fgSoft).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
