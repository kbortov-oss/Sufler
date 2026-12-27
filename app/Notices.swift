import AppKit
import SwiftUI

/// A warning (microphone changed and so on): light plate at night, dark by day.
/// A second line after a newline is set small in mono.
struct WarnBox: View {
    let text: String
    @Environment(\.palette) private var p
    var body: some View {
        let parts = text.split(separator: "\n", maxSplits: 1).map(String.init)
        HStack(spacing: 10) {
            Icon(glyph: .warning, color: p.warnFg)
            VStack(alignment: .leading, spacing: 2) {
                Text(parts.first ?? "").style(.button)
                if parts.count > 1 { Text(parts[1]).style(.label).opacity(0.72) }
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(p.warnFg)
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(p.warnBg)
        .accessibilityElement(children: .combine)
    }
}

/// An error: filled with the accent colour, so it is the one accent on screen.
struct ErrorBox: View {
    let problem: Problem
    let canFix: Bool
    @Environment(\.palette) private var p

    /// Human wording for known problems; others are shown as they are.
    private var copy: (title: String, body: String, path: String, pane: String) {
        switch problem {
        case .screenAccess: return (S.noScreenTitle, S.noScreenBody, S.noScreenPath, "Privacy_ScreenCapture")
        case .micAccess: return (S.noMicTitle, S.noMicBody, S.noMicPath, "Privacy_Microphone")
        case let .other(text): return (S.genericProblem, text, "", "")
        }
    }

    var body: some View {
        let c = copy
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Icon(glyph: .error, color: p.errorFg)
                Text(c.title).style(.title).frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
            }
            Text(c.body).style(.body).fixedSize(horizontal: false, vertical: true)
            if !c.path.isEmpty { Text(c.path).style(.label).fixedSize(horizontal: false, vertical: true) }
            if canFix, !c.pane.isEmpty {
                Button { open(c.pane) } label: { PrimaryLabel(title: S.openSettings) }
                    .buttonStyle(PrimaryStyle())
            }
        }
        .foregroundStyle(p.errorFg)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(p.errorBg)
    }

    private func open(_ pane: String) {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") else { return }
        NSWorkspace.shared.open(url)
    }
}

/// No agent connected: a quiet outlined plate, cards still work.
struct AgentOffBox: View {
    @Environment(\.palette) private var p
    var body: some View {
        HStack(spacing: 10) {
            Icon(glyph: .square, color: p.fgSoft)
            Text(S.agentOff).style(.small).foregroundStyle(p.fgSoft)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12).frame(height: 36)
        .overlay { Rectangle().strokeBorder(p.line) }
    }
}

/// No cards.json yet: where to put it. Listening and agent hints still work.
struct NoCardsBox: View {
    @Environment(\.palette) private var p
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(S.noCardsTitle).style(.button).foregroundStyle(p.fg)
            Text(S.noCardsBody).style(.small).foregroundStyle(p.fgSoft).fixedSize(horizontal: false, vertical: true)
            Text(Home.cards.path).style(.label).foregroundStyle(p.fgMute).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
        }
        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
        .overlay { Rectangle().strokeBorder(p.line) }
    }
}
