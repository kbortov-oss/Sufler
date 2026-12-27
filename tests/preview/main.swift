import AppKit
import SwiftUI
// Window snapshots without recording audio: pv SCENE [--theme night|paper]
// Scenes: start picked listening cue compact mic-changed no-audio agent-off
// Data is synthetic: the example cards and a made-up conversation, never a real meeting.
MainActor.assumeIsolated {
    let app = NSApplication.shared; app.setActivationPolicy(.accessory)
    FileHandle.standardError.write((Fonts.register().joined(separator: "\n") + "\n").data(using: .utf8)!)
    let s = Session(), clock = ThemeClock(), scene = CommandLine.arguments[1]
    guard s.topics.count >= 4 else { FileHandle.standardError.write("no example cards in SUFLER_HOME\n".data(using: .utf8)!); exit(1) }
    let topic = { (i: Int) in s.topics[i] }
    let says = { (rows: [(Bool, String, String)]) in rows.map { Line(mine: $0.0, text: S.ru ? $0.2 : $0.1) } }
    // A recorded-looking wave: bar heights 0…55 turned back into volume levels.
    let level = { (h: Double) in Float(pow(h / 55 / 2.3, 2)) }
    let they: [Double] = [34, 37, 19, 24, 32, 35, 17, 50, 38, 31, 25, 46, 41, 17, 34, 23, 41, 20, 37, 34, 21, 16, 52, 54, 19, 32, 53, 22, 31, 36, 41, 25, 21, 54, 32,
                          3, 4, 3, 2, 5, 3, 3, 2, 6, 3, 6, 4, 3, 5, 4, 5, 5, 2, 3, 4, 2, 2, 4, 5, 5, 6, 3, 4]
    let me: [Double] = [3, 2, 5, 3, 4, 2, 5, 3, 3, 3, 5, 4, 3, 4, 4, 1, 5, 4, 5, 2, 2, 3, 5, 4, 5, 3, 3, 4, 2, 4, 3, 4, 3, 4, 1, 3, 3, 1, 3, 2,
                        47, 46, 33, 19, 19, 45, 19, 37, 33, 25, 41, 13, 15, 47, 38, 42, 34, 47, 48, 17, 21, 47, 48]
    let mini = { (h: [Double]) in h.map { Float(pow($0 / 11 / 2.3, 2)) } }
    let miniThey = mini([7, 7, 4, 5, 6, 7, 3, 10, 8, 6, 5, 9, 8, 3, 7, 5, 8] + Array(repeating: 1, count: 13))
    let miniMe = mini(Array(repeating: 1, count: 19) + [4, 4, 5, 9, 7, 8, 5, 5, 8, 3, 8])
    var mic = "USB microphone", h: CGFloat = 680, seconds = 42.0
    s.agentOnline = true
    if scene != "start" && scene != "picked" {
        s.recording = true; s.ready = true
        s.theirWave = they.map(level); s.myWave = me.map(level)
    }
    let mill = s.topics.count > 5 ? topic(5) : topic(1)   // the "Old Mill" card in both example files
    let cafes = s.topics.first { !$0.parts.isEmpty } ?? topic(0)
    switch scene {
    case "picked": s.show(cafes)
    case "listening":
        s.lines = says([(false, "Morning! Can you hear me?", "Доброе утро! Слышно меня?"), (true, "Yes, all good. Let's start with the cafés.", "Да, все хорошо. Начнем с кофеен."),
                        (false, "Sure. My video may freeze, the connection is a bit slow today.", "Давай. Видео может подвисать, интернет сегодня медленный.")])
    case "cue", "compact":
        seconds = 755
        s.lines = says([(false, "Why is December so much bigger than October?", "Почему декабрь настолько больше октября?"),
                        (true, "Mostly the holiday gift boxes.", "В основном подарочные наборы."),
                        (false, "And what if we close the café by the old mill for winter?", "А если закрыть Мельницу на зиму?")])
        [topic(0), mill].forEach { s.show($0) }
        s.cue = Hint(["kind": "hint", "title": S.ru ? "Закрыть Мельницу на зиму?" : "Close Old Mill for winter?",
                      "text": S.ru ? "Минус треть выручки кофеен. Аренда идет и без продаж: 94 тыс. $ в год на все точки."
                                   : "That is a third of café revenue. Rent keeps running anyway: 94 k$ a year across sites.",
                      "figures": [["value": "271", "unit": S.ru ? "тыс. $" : "k$", "label": S.ru ? "выручка Мельницы за год" : "Old Mill revenue this year"]]])
        s.theirWave = miniThey; s.myWave = miniMe
        if scene == "compact" { s.compact = true; h = 300 }
    case "mic-changed":
        seconds = 497; mic = S.ru ? "встроенный микрофон" : "built-in microphone"
        s.warning = "\(S.micChanged)\nUSB microphone → \(mic)"
        s.lines = says([(false, "Let's look at wholesale.", "Давай про опт."), (true, "Thirty-seven office accounts now.", "Сейчас тридцать семь офисов."),
                        (false, "Sorry, you are breaking up.", "Прости, тебя плохо слышно.")])
    case "no-audio":
        seconds = 8; mic = S.ru ? "встроенный микрофон" : "built-in microphone"
        s.problem = .screenAccess; s.needsPermission = true
        s.lines = says([(true, "Good morning.", "Доброе утро."), (true, "Let's start with the cafés.", "Начнем с кофеен.")])
    case "agent-off":
        seconds = 51
        s.agentOnline = false
        s.theirWave = miniThey; s.myWave = miniMe
        s.show(cafes)
        s.lines = says([(false, "I got the files, thanks.", "Файлы получил, спасибо."), (true, "Great.", "Отлично."),
                        (false, "I would like to go through the cafés first.", "Хочу сначала пройтись по кофейням.")])
    default: break
    }
    s.started = Date().addingTimeInterval(2 - seconds)   // the snapshot is taken 2 s after launch
    let w = NSWindow(contentRect: .init(x: 80, y: 120, width: 408, height: h), styleMask: [.borderless], backing: .buffered, defer: false)
    w.isOpaque = false; w.backgroundColor = .clear; w.hasShadow = false
    w.contentView = NSHostingView(rootView: PanelView(session: s, clock: clock, mic: mic)); w.level = .floating; w.orderFrontRegardless()
    print(w.windowNumber); fflush(stdout)
    DispatchQueue.main.asyncAfter(deadline: .now() + 4) { exit(0) }
    app.run()
}
