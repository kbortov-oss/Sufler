import Foundation
import SwiftUI

/// Switches the theme by the sun: once a minute compares the time with sunrise and sunset.
/// Forced: argument `--theme night|paper`, variable SUFLER_THEME or config.json "theme".
@MainActor
final class ThemeClock: ObservableObject {
    @Published private(set) var mode: Mode
    let forced: Mode?
    let place: Place.Point
    private var timer: Timer?

    static let checkEvery: TimeInterval = 60
    static let fade: Double = 0.6

    var palette: Palette { .of(mode) }

    init(arguments: [String] = CommandLine.arguments, environment: [String: String] = ProcessInfo.processInfo.environment,
         config: Config = .shared) {
        forced = Self.override(arguments: arguments, environment: environment, config: config)
        place = Place.current(config: config)
        mode = forced ?? Self.modeBySun(at: Date(), place: place)
        guard forced == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: Self.checkEvery, repeats: true) { _ in
            Task { @MainActor [weak self] in self?.tick() }
        }
    }

    private func tick() {
        let next = Self.modeBySun(at: Date(), place: place)
        guard next != mode else { return }
        withAnimation(.easeInOut(duration: Self.fade)) { mode = next }
    }

    nonisolated static func modeBySun(at date: Date, place: Place.Point) -> Mode {
        Sun.isDaylight(at: date, lat: place.lat, lon: place.lon) ? .paper : .night
    }

    nonisolated static func override(arguments: [String], environment: [String: String], config: Config) -> Mode? {
        if let i = arguments.firstIndex(of: "--theme"), i + 1 < arguments.count, let m = Mode(rawValue: arguments[i + 1]) { return m }
        if let m = environment["SUFLER_THEME"].flatMap(Mode.init(rawValue:)) { return m }
        return Mode(rawValue: config.theme)
    }
}
