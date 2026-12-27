import Foundation

/// Offline sunrise and sunset, NOAA General Solar Position Calculations.
/// No network and no geolocation: coordinates are passed in. Accurate to about a minute.
enum Sun {
    enum Day: Equatable {
        case normal(sunrise: Date, sunset: Date)
        case polarDay      // the sun does not set
        case polarNight    // the sun does not rise
    }

    /// Zenith 90.833°: atmospheric refraction plus the solar disc radius, as NOAA uses.
    private static let zenith = 90.833 * Double.pi / 180

    /// Sunrise and sunset on the calendar day of `date` (in time zone `zone`) at this point.
    static func day(at date: Date, lat: Double, lon: Double, zone: TimeZone = .current) -> Day {
        var here = Calendar(identifier: .gregorian)
        here.timeZone = zone
        // Local noon: its UTC date equals the local date for any offset from −12 to +12.
        let solar = here.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let midnight = utc.startOfDay(for: solar)
        let doy = Double(utc.ordinality(of: .day, in: .year, for: solar) ?? 1)
        let length = utc.range(of: .day, in: .year, for: solar)?.count ?? 365

        guard let rise = event(doy: doy, days: Double(length), lat: lat, lon: lon, rising: true),
              let set = event(doy: doy, days: Double(length), lat: lat, lon: lon, rising: false) else {
            return polar(doy: doy, days: Double(length), lat: lat)
        }
        return .normal(sunrise: midnight.addingTimeInterval(rise * 60), sunset: midnight.addingTimeInterval(set * 60))
    }

    /// Daylight: from sunrise to sunset.
    static func isDaylight(at date: Date, lat: Double, lon: Double, zone: TimeZone = .current) -> Bool {
        switch day(at: date, lat: lat, lon: lon, zone: zone) {
        case .polarDay: return true
        case .polarNight: return false
        case let .normal(sunrise, sunset): return date >= sunrise && date < sunset
        }
    }

    /// Minutes after UTC midnight. Two passes: the second refines declination at the event time.
    private static func event(doy: Double, days: Double, lat: Double, lon: Double, rising: Bool) -> Double? {
        var minutes = 720.0
        for _ in 0..<2 {
            let (eqtime, decl) = position(doy: doy, days: days, hour: minutes / 60)
            guard let ha = hourAngle(lat: lat, decl: decl) else { return nil }
            minutes = 720 - 4 * (lon + (rising ? ha : -ha)) - eqtime
        }
        return minutes
    }

    private static func polar(doy: Double, days: Double, lat: Double) -> Day {
        let (_, decl) = position(doy: doy, days: days, hour: 12)
        let latR = lat * .pi / 180
        let cosH = cos(zenith) / (cos(latR) * cos(decl)) - tan(latR) * tan(decl)
        return cosH < -1 ? .polarDay : .polarNight
    }

    /// Sunrise hour angle in degrees; nil when the sun stays above or below the horizon all day.
    private static func hourAngle(lat: Double, decl: Double) -> Double? {
        let latR = lat * .pi / 180
        let cosH = cos(zenith) / (cos(latR) * cos(decl)) - tan(latR) * tan(decl)
        guard (-1...1).contains(cosH) else { return nil }
        return acos(cosH) * 180 / .pi
    }

    /// Equation of time (minutes) and solar declination (radians) from the fractional year.
    private static func position(doy: Double, days: Double, hour: Double) -> (Double, Double) {
        let g = 2 * Double.pi / days * (doy - 1 + (hour - 12) / 24)
        let eqtime = 229.18 * (0.000075 + 0.001868 * cos(g) - 0.032077 * sin(g) - 0.014615 * cos(2 * g) - 0.040849 * sin(2 * g))
        let decl = 0.006918 - 0.399912 * cos(g) + 0.070257 * sin(g) - 0.006758 * cos(2 * g)
            + 0.000907 * sin(2 * g) - 0.002697 * cos(3 * g) + 0.00148 * sin(3 * g)
        return (eqtime, decl)
    }
}
