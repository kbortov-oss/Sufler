import Foundation

/// Approximate coordinates for the sunrise/sunset theme, without geolocation.
/// Order: config.json "location" → the system time zone's reference city (zone.tab) → longitude from the UTC offset.
enum Place {
    struct Point: Equatable { let lat: Double, lon: Double; let source: String }

    static let zoneTab = URL(fileURLWithPath: "/usr/share/zoneinfo/zone.tab")

    static func current(config: Config = .shared, zone: TimeZone = .current, table: URL = zoneTab) -> Point {
        if let lat = config.latitude, let lon = config.longitude { return Point(lat: lat, lon: lon, source: "config") }
        if let text = try? String(contentsOf: table, encoding: .utf8), let p = fromZoneTab(text, zone: zone.identifier) { return p }
        return fromOffset(zone)
    }

    /// zone.tab rows: country, ISO 6709 coordinates (+DDMM±DDDMM or with seconds), zone id.
    static func fromZoneTab(_ text: String, zone: String) -> Point? {
        for line in text.split(separator: "\n") where !line.hasPrefix("#") {
            let cols = line.split(separator: "\t")
            guard cols.count >= 3, cols[2] == zone, let (lat, lon) = parse6709(String(cols[1])) else { continue }
            return Point(lat: lat, lon: lon, source: "zone.tab")
        }
        return nil
    }

    /// Fallback: equator and 15° per hour of UTC offset. Day length is then about 12 hours.
    static func fromOffset(_ zone: TimeZone) -> Point {
        let hours = Double(zone.secondsFromGMT()) / 3600
        return Point(lat: 0, lon: max(-180, min(180, hours * 15)), source: "utc-offset")
    }

    static func parse6709(_ s: String) -> (Double, Double)? {
        let signs = s.indices.filter { s[$0] == "+" || s[$0] == "-" }
        guard signs.count == 2 else { return nil }
        let lat = String(s[signs[0]..<signs[1]]), lon = String(s[signs[1]...])
        guard let a = degrees(lat, width: 2), let b = degrees(lon, width: 3) else { return nil }
        return (a, b)
    }

    private static func degrees(_ s: String, width: Int) -> Double? {
        let sign: Double = s.hasPrefix("-") ? -1 : 1
        let digits = Array(s.dropFirst())
        guard digits.count >= width + 2, digits.allSatisfy(\.isNumber) else { return nil }
        let part = { (from: Int, len: Int) in Double(String(digits[from..<min(from + len, digits.count)])) ?? 0 }
        let value = part(0, width) + part(width, 2) / 60 + (digits.count > width + 2 ? part(width + 2, 2) / 3600 : 0)
        return sign * value
    }
}
