import AppKit
import AVFoundation
import SwiftUI

struct Line: Identifiable { let id = UUID(); let mine: Bool; let text: String }
struct Figure { let label: String; let value: String; var unit = "" }
struct Month { let label: String; let value: String; let amount: Double }

/// A card from cards.json or a hint from the agent (hints.jsonl).
struct Hint: Identifiable {
    let id = UUID()
    let kind: String, title: String, text: String
    var short = ""
    var group = ""
    var figures: [Figure] = []
    var months: [Month] = []
    var parts: [String] = []

    init(_ r: [String: Any]) {
        let string = { (d: [String: Any], k: String) in (d[k] as? String) ?? (d[k] as? NSNumber)?.stringValue ?? "" }
        kind = string(r, "kind"); title = string(r, "title"); text = string(r, "text")
        short = string(r, "short").isEmpty ? title : string(r, "short")
        group = string(r, "group")
        figures = (r["figures"] as? [[String: Any]] ?? []).map { Figure(label: string($0, "label"), value: string($0, "value"), unit: string($0, "unit")) }
        months = (r["months"] as? [[String: Any]] ?? []).map {
            Month(label: string($0, "label"), value: string($0, "value"),
                  amount: ($0["amount"] as? NSNumber)?.doubleValue ?? Self.number(string($0, "value")))
        }
        parts = r["parts"] as? [String] ?? []
    }

    var heading: String { short.isEmpty ? title : short }

    /// "1 234,5", "1,234.5" or "12%" -> number; 0 when there is none. Same rules as asr/cards.py.
    static func number(_ raw: String) -> Double {
        var digits = raw.filter { $0.isNumber || $0 == "," || $0 == "." || $0 == "-" }
        if digits.contains(","), digits.contains(".") { digits.removeAll { $0 == "," } }
        return Double(digits.replacingOccurrences(of: ",", with: ".")) ?? 0
    }
}

/// What stops the meeting from being heard. The error box words it.
enum Problem: Equatable {
    case screenAccess, micAccess, other(String)
}

/// Reads new complete lines of a growing jsonl file.
struct Tail {
    let url: URL
    var offset: UInt64 = 0
    mutating func rows() -> [[String: Any]] {
        guard let file = try? FileHandle(forReadingFrom: url) else { return [] }
        defer { try? file.close() }
        try? file.seek(toOffset: offset)
        guard let data = try? file.readToEnd(), let end = data.lastIndex(of: 10) else { return [] }
        let whole = data[data.startIndex...end]
        offset += UInt64(whole.count)
        return whole.split(separator: 10).compactMap { try? JSONSerialization.jsonObject(with: Data($0)) as? [String: Any] }
    }
}

@MainActor
final class Session: ObservableObject {
    @Published var recording = false
    @Published var busy = false
    @Published var lines: [Line] = []
    @Published var cue: Hint?                 // the latest agent hint
    @Published var facts: [Hint] = []         // cards with figures, newest first
    @Published var topics: [Hint] = []
    @Published var agentOnline = false
    @Published var compact = false { didSet { onCompact(compact) } }
    @Published var theirWave: [Float] = []
    @Published var myWave: [Float] = []
    var onCompact: (Bool) -> Void = { _ in }
    @Published var problem: Problem?
    @Published var warning = ""
    @Published var needsPermission = false
    @Published var ready = false
    @Published var started = Date()

    private let recorder = Recorder()
    private var worker: Process?
    private var folder: URL?
    private var transcript = Tail(url: Home.root), advice = Tail(url: Home.root)
    private var timer: Timer?
    private var awake: NSObjectProtocol?

    static let waveLength = 120
    static let lineLimit = 200
    static let agentTimeout: TimeInterval = 5
    static let micTimeout: TimeInterval = 6

    init() {
        topics = Self.loadCards()
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in Task { @MainActor in self.checkAgent() } }
    }

    static func loadCards(from url: URL = Home.cards) -> [Hint] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        guard let rows = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] else {
            NSLog("Sufler: cards.json is not a list of cards, ignored")
            return []
        }
        return rows.map(Hint.init).filter { !$0.title.isEmpty }
    }

    func show(_ topic: Hint) { facts = [topic] + facts.filter { $0.title != topic.title }.prefix(9) }

    /// follow.py touches agent.alive every 0.3 s: shows whether an agent is really listening.
    private func checkAgent() {
        let touched = (try? FileManager.default.attributesOfItem(atPath: Home.alive.path)[.modificationDate]) as? Date ?? .distantPast
        let online = Date().timeIntervalSince(touched) < Self.agentTimeout
        if online != agentOnline { agentOnline = online }
    }

    func toggle() { Task { recording ? await stop() : await start() } }

    func start() async {
        guard !busy, !recording else { return }
        busy = true
        defer { busy = false }
        problem = nil
        guard await AVCaptureDevice.requestAccess(for: .audio) else { return ask(.micAccess, "Privacy_Microphone") }
        guard CGPreflightScreenCaptureAccess() || CGRequestScreenCaptureAccess() else { return ask(.screenAccess, "Privacy_ScreenCapture") }
        guard let python = Worker.python(), let script = Worker.script else { problem = .other(S.noPython); return }
        do {
            try Home.prepare()
            let stamp = DateFormatter(); stamp.dateFormat = "yyyy-MM-dd_HH-mm-ss"
            let dir = Home.sessions.appendingPathComponent(stamp.string(from: Date()))
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            folder = dir
            recorder.onProblem = { text in Task { @MainActor in self.warning = text } }
            try await recorder.start(in: dir)
            let link = Home.sessions.appendingPathComponent("current")
            try? FileManager.default.removeItem(at: link)
            try FileManager.default.createSymbolicLink(at: link, withDestinationURL: dir)
            transcript = Tail(url: dir.appendingPathComponent("transcript.jsonl"))
            advice = Tail(url: dir.appendingPathComponent("hints.jsonl"))
            lines = []; facts = []; cue = nil; theirWave = []; myWave = []; ready = false; started = Date(); recording = true; needsPermission = false
            awake = ProcessInfo.processInfo.beginActivity(options: [.idleSystemSleepDisabled, .userInitiated], reason: S.meetingActivity)
            launchWorker(python: python, script: script)
            timer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { _ in Task { @MainActor in self.tick() } }
        } catch {
            await recorder.stop()
            problem = .other(S.cannotStart(error.localizedDescription))
        }
    }

    func stop() async {
        busy = true
        defer { busy = false }
        recording = false
        await recorder.stop()
        if let folder { FileManager.default.createFile(atPath: folder.appendingPathComponent("stopped").path, contents: nil) }
        try? await Task.sleep(for: .seconds(3))
        tick()
        timer?.invalidate()
        if let awake { ProcessInfo.processInfo.endActivity(awake) }
        warning = ""
    }

    private func ask(_ p: Problem, _ pane: String) {
        problem = p
        needsPermission = true
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") { NSWorkspace.shared.open(url) }
    }

    /// The worker runs offline: the model must already be in the local Hugging Face cache.
    private func launchWorker(python: URL, script: URL) {
        guard let folder else { return }
        let p = Process()
        p.executableURL = python
        p.arguments = [script.path, folder.path]
        p.environment = ProcessInfo.processInfo.environment.merging([
            "HF_HUB_OFFLINE": "1", "SUFLER_HOME": Home.root.path, "PATH": "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin",
        ]) { $1 }
        let log = folder.appendingPathComponent("asr.log")
        if !FileManager.default.fileExists(atPath: log.path) { FileManager.default.createFile(atPath: log.path, contents: nil) }
        let handle = try? FileHandle(forWritingTo: log)
        _ = try? handle?.seekToEnd()
        p.standardOutput = handle
        p.standardError = handle
        p.terminationHandler = { _ in
            Task { @MainActor in
                guard self.recording else { return }
                self.warning = S.workerRestart
                try? await Task.sleep(for: .seconds(1))
                if self.recording { self.launchWorker(python: python, script: script) }
            }
        }
        do { try p.run(); worker = p } catch { problem = .other(S.workerFailed(error.localizedDescription)) }
    }

    private func tick() {
        guard let folder else { return }
        myWave = (myWave + [recorder.microphone?.level ?? 0]).suffix(Self.waveLength)
        theirWave = (theirWave + [recorder.system?.level ?? 0]).suffix(Self.waveLength)
        if !ready, FileManager.default.fileExists(atPath: folder.appendingPathComponent("asr.status").path) { ready = true; warning = "" }
        for r in transcript.rows() {
            lines = (lines + [Line(mine: (r["who"] as? String) == "me", text: r["text"] as? String ?? "")]).suffix(Self.lineLimit)
        }
        for r in advice.rows() {
            let h = Hint(r)
            if h.kind == "hint" { cue = h } else { show(h) }
        }
        if recording, Date().timeIntervalSince(started) > 8, let mic = recorder.microphone, Date().timeIntervalSince(mic.lastBuffer) > Self.micTimeout {
            warning = S.micSilent
        }
    }
}
