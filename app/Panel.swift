import AVFoundation
import SwiftUI

/// The window: header, a screen for the current state, footer with the main button. Theme from ThemeClock.
struct PanelView: View {
    @ObservedObject var session: Session
    @ObservedObject var clock: ThemeClock
    var hide: () -> Void = {}
    var mic = Devices.mic

    @State private var group: String?
    @State private var query = ""
    @State private var searchOpen = false
    @FocusState private var searching: Bool

    private var p: Palette { clock.palette }
    private var picked: Hint? { session.recording ? nil : session.facts.first }

    var body: some View {
        VStack(spacing: 0) {
            header
            if session.recording {
                MeetingScreen(session: session, query: $query, searching: $searching, searchOpen: searchOpen, mic: mic)
            } else {
                before
                footer
            }
        }
        .padding(1)   // the window border sits outside the content
        .frame(minWidth: 360, maxWidth: .infinity, minHeight: 200, maxHeight: .infinity, alignment: .top)
        .background { ZStack { p.bg; Glow() } }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(p.line))
        .background { shortcuts }
        .environment(\.palette, p)
        .environment(\.colorScheme, p.mode == .night ? .dark : .light)
        .tint(p.fg)
        .onChange(of: session.recording) { group = nil; query = ""; searchOpen = false }
    }

    // MARK: header

    private var header: some View {
        HStack(spacing: session.recording ? 10 : 8) {
            if session.recording {
                RecDot()
                Clock(started: session.started)
                if session.cue != nil || !session.facts.isEmpty || session.compact {
                    Waves(theirs: session.theirWave, mine: session.myWave, big: false, silent: session.problem != nil).frame(width: 120)
                }
            } else if let title = picked?.heading ?? group {
                IconButton(glyph: .back, help: S.back) { back() }
                Text(title).style(.wordmark).foregroundStyle(p.fg).lineLimit(1)
            } else {
                Text(S.appName).style(.wordmark).foregroundStyle(p.fg)
            }
            Spacer(minLength: 0)
            HStack(spacing: 2) {
                if session.recording, !session.compact {
                    IconButton(glyph: .stop, help: S.stop, action: session.toggle).disabled(session.busy)
                }
                IconButton(glyph: session.compact ? .expand : .collapse, help: session.compact ? S.expand : S.collapse) {
                    session.compact.toggle()
                }
                IconButton(glyph: .close, help: S.hide, action: hide)
            }
        }
        .padding(.leading, session.recording || (picked == nil && group == nil) ? 16 : 8).padding(.trailing, 8)
        .frame(height: 44)
    }

    // MARK: before the meeting

    @ViewBuilder private var before: some View {
        if let hint = picked { CardScreen(hint: hint, topics: session.topics, pick: session.show) }
        else if let name = group {
            GroupScreen(topics: Catalog.groups(session.topics).first { $0.name == name }?.topics ?? []) { session.show($0) }
        } else if !session.compact {
            StartScreen(session: session, query: $query, searching: $searching) { group = $0 }
        } else { Spacer(minLength: 0) }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(action: session.toggle) { PrimaryLabel(title: session.busy ? S.starting : S.listen, keys: "⌘L") }
                .buttonStyle(PrimaryStyle()).disabled(session.busy)
                .keyboardShortcut("l", modifiers: .command)
            if picked == nil, group == nil {
                Text(S.footer).style(.label).foregroundStyle(p.fgMute).lineLimit(1)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .overlay(alignment: .top) { Rectangle().fill(p.line).frame(height: 1) }
    }

    private func back() {
        if picked != nil { session.facts = [] } else { group = nil }
    }

    /// ⌘K from any state opens search, Esc closes it.
    private var shortcuts: some View {
        ZStack {
            Button("") {
                if session.recording { searchOpen = true } else { session.facts = []; group = nil }
                DispatchQueue.main.async { searching = true }
            }.keyboardShortcut("k", modifiers: .command)
            Button("") { query = ""; searchOpen = false; searching = false }.keyboardShortcut(.escape, modifiers: [])
        }.opacity(0).allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// Recording time: 00:42, after an hour 1:02:03.
struct Clock: View {
    let started: Date
    @Environment(\.palette) private var p
    var body: some View {
        TimelineView(.periodic(from: started, by: 1)) { ctx in
            let s = max(0, Int(ctx.date.timeIntervalSince(started)))
            Text(s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) : String(format: "%02d:%02d", s / 60, s % 60))
                .style(.figureS).foregroundStyle(p.fg).monospacedDigit()
        }
    }
}

/// Glow at the bottom of the window: two blurred ellipses.
struct Glow: View {
    @Environment(\.palette) private var p
    var body: some View {
        GeometryReader { g in
            // In the compact window the ellipses sit below the edge, only the bottom glows.
            let short = g.size.height < 400
            ZStack {
                Ellipse().fill(p.glow1).frame(width: 520, height: 360).position(x: 100, y: g.size.height + (short ? 50 : -61))
                Ellipse().fill(p.glow2).frame(width: 320, height: 220).position(x: 360, y: g.size.height + (short ? 40 : -31))
            }.blur(radius: 55)
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// Microphone name for the legend. SUFLER_MIC replaces it in previews.
enum Devices {
    static var mic: String {
        if let name = ProcessInfo.processInfo.environment["SUFLER_MIC"] { return name }
        return AVCaptureDevice.default(for: .audio)?.localizedName ?? S.microphone
    }
}
