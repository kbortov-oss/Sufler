import AppKit
import SwiftUI

final class GlassPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let session = Session()
    let clock = ThemeClock()
    var panel: NSPanel!

    static let width: CGFloat = 408
    static let fullHeight: CGFloat = 680
    static let compactHeight: CGFloat = 300

    func applicationDidFinishLaunching(_ note: Notification) {
        Fonts.register()
        do { try Home.prepare() } catch { NSLog("Sufler: cannot create the data folder: \(error.localizedDescription)") }
        let screen = NSScreen.main?.visibleFrame ?? .init(x: 0, y: 0, width: 1200, height: 800)
        let height = min(Self.fullHeight, screen.height - 40)
        panel = GlassPanel(contentRect: .init(x: screen.maxX - Self.width - 16, y: screen.maxY - height - 16, width: Self.width, height: height),
                           styleMask: [.borderless, .resizable, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.title = S.appName
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.sharingType = .none          // invisible to screen sharing and screenshots of other apps
        panel.isReleasedWhenClosed = false
        panel.minSize = .init(width: 360, height: 220)
        panel.contentView = NSHostingView(rootView: PanelView(session: session, clock: clock, hide: { [weak self] in self?.panel.orderOut(nil) }))
        session.onCompact = { [weak self] in self?.resize(compact: $0) }
        panel.orderFrontRegardless()
        if CommandLine.arguments.contains("--start") { Task { await session.start() } }
    }

    private func resize(compact: Bool) {
        var frame = panel.frame
        let height = compact ? Self.compactHeight : Self.fullHeight
        frame.origin.y += frame.height - height
        frame.size.height = height
        panel.setFrame(frame, display: true, animate: true)
    }

    func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows: Bool) -> Bool { panel.orderFrontRegardless(); return true }

    func applicationShouldTerminate(_ app: NSApplication) -> NSApplication.TerminateReply {
        guard session.recording else { return .terminateNow }
        Task { await session.stop(); app.reply(toApplicationShouldTerminate: true) }
        return .terminateLater
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.regular)
    withExtendedLifetime(delegate) { app.run() }
}
