import AppKit
import CoreText
import SwiftUI

/// Fonts ship in the bundle (Contents/Resources/Fonts, ATSApplicationFontsPath).
/// Without a bundle (previews, tests) the files are registered from fonts/. No font: system font, no crash.
enum Fonts {
    enum Family: String {
        case exo = "Exo2-Regular", golos = "GolosText-Regular", mono = "JetBrainsMono-Regular"
        var file: String { ["Exo2-Regular": "Exo2", "GolosText-Regular": "GolosText", "JetBrainsMono-Regular": "JetBrainsMono"][rawValue]! }
    }

    private static let weightAxis = NSNumber(value: 0x7767_6874)   // 'wght'
    nonisolated(unsafe) private static var cache: [String: NSFont] = [:]
    private static let lock = NSLock()

    /// Where to look when the bundle did not provide the font.
    @MainActor private static var folders: [URL] {
        var list: [URL] = []
        if let res = Bundle.main.resourceURL { list.append(res.appendingPathComponent("Fonts")) }
        if let env = ProcessInfo.processInfo.environment["SUFLER_FONTS"] { list.append(URL(fileURLWithPath: env)) }
        list.append(URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("fonts"))
        return list
    }

    /// Call once at launch. Returns where each font came from, for logs and previews.
    @discardableResult @MainActor
    static func register() -> [String] {
        [Family.exo, .golos, .mono].map { family in
            if NSFont(name: family.rawValue, size: 12) != nil { return "\(family.file): already available" }
            for dir in folders {
                let url = dir.appendingPathComponent(family.file + ".ttf")
                guard FileManager.default.fileExists(atPath: url.path) else { continue }
                var error: Unmanaged<CFError>?
                if CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error), NSFont(name: family.rawValue, size: 12) != nil {
                    return "\(family.file): \(url.path)"
                }
            }
            NSLog("Sufler: font \(family.file) not found, using the system font")
            return "\(family.file): missing, system font"
        }
    }

    /// A font of the given weight from the variable file; without the file, the system font of that weight.
    static func nsFont(_ family: Family, _ size: CGFloat, _ weight: CGFloat) -> NSFont {
        let key = "\(family.rawValue)-\(size)-\(weight)"
        lock.lock(); defer { lock.unlock() }
        if let hit = cache[key] { return hit }
        let made: NSFont
        if let base = NSFont(name: family.rawValue, size: size) {
            let descriptor = base.fontDescriptor.addingAttributes([.variation: [weightAxis: weight]])
            made = NSFont(descriptor: descriptor, size: size) ?? base
        } else {
            let w = NSFont.Weight(rawValue: (weight - 400) / 500 * 0.62)
            made = family == .mono ? .monospacedSystemFont(ofSize: size, weight: w) : .systemFont(ofSize: size, weight: w)
        }
        cache[key] = made
        return made
    }

    static func font(_ family: Family, _ size: CGFloat, _ weight: CGFloat) -> Font { Font(nsFont(family, size, weight)) }
}
