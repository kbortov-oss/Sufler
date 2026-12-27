import Foundation

/// Sufler's data folder: $SUFLER_HOME, otherwise ~/Library/Application Support/Sufler.
/// It holds config.json, cards.json, prompt.txt and sessions/.
enum Home {
    static var root: URL {
        if let raw = ProcessInfo.processInfo.environment["SUFLER_HOME"], !raw.trimmingCharacters(in: .whitespaces).isEmpty {
            return URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: true)
        }
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        return support.appendingPathComponent("Sufler", isDirectory: true)
    }

    static var sessions: URL { root.appendingPathComponent("sessions", isDirectory: true) }
    static var cards: URL { root.appendingPathComponent("cards.json") }
    static var alive: URL { sessions.appendingPathComponent("agent.alive") }

    /// Creates the folder with owner-only access. Meeting audio lives here.
    static func prepare() throws {
        try FileManager.default.createDirectory(at: sessions, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    }
}

/// config.json in the data folder. Every field is optional; a broken file falls back to defaults.
struct Config {
    var uiLanguage = "auto"            // auto | en | ru
    var theme = "auto"                 // auto | paper | night
    var latitude: Double?
    var longitude: Double?
    var agentName = ""
    var python = ""

    static let shared = Config.load()

    static func load(from file: URL = Home.root.appendingPathComponent("config.json")) -> Config {
        guard let data = try? Data(contentsOf: file) else { return Config() }
        guard let row = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            NSLog("Sufler: config.json is not a JSON object, using defaults")
            return Config()
        }
        return Config(row)
    }

    init() {}

    init(_ row: [String: Any]) {
        let text = { (key: String) in (row[key] as? String)?.trimmingCharacters(in: .whitespaces) ?? "" }
        uiLanguage = text("ui_language").isEmpty ? "auto" : text("ui_language").lowercased()
        theme = text("theme").isEmpty ? "auto" : text("theme").lowercased()
        agentName = text("agent_name")
        python = text("python")
        if let place = row["location"] as? [String: Any],
           let lat = (place["lat"] as? NSNumber)?.doubleValue, let lon = (place["lon"] as? NSNumber)?.doubleValue {
            if (-90...90).contains(lat), (-180...180).contains(lon) { latitude = lat; longitude = lon }
            else { NSLog("Sufler: location in config.json is out of range, ignored") }
        }
    }
}

/// Where the transcription worker lives and which Python runs it.
enum Worker {
    /// SUFLER_PYTHON, then config.json "python", then the path written into Info.plist by scripts/build.sh.
    static func python(config: Config = .shared) -> URL? {
        let env = ProcessInfo.processInfo.environment["SUFLER_PYTHON"] ?? ""
        let built = Bundle.main.object(forInfoDictionaryKey: "SuflerPython") as? String ?? ""
        let path = [env, config.python, built].first { !$0.isEmpty }.map { ($0 as NSString).expandingTildeInPath }
        guard let path, FileManager.default.isExecutableFile(atPath: path) else { return nil }
        return URL(fileURLWithPath: path)
    }

    /// worker.py copied into the bundle at build time.
    static var script: URL? {
        guard let url = Bundle.main.resourceURL?.appendingPathComponent("asr/worker.py"),
              FileManager.default.fileExists(atPath: url.path) else { return nil }
        return url
    }
}
