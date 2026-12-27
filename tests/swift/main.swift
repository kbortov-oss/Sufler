import Foundation
// Offline checks of the pure Swift logic: sun, place, config, catalog, strings. Run: scripts/check.sh
// Sun reference: published sunrise/sunset tables for London (51.5072, -0.1276), 2026.
// 21.06.2026: sunrise 04:43, sunset 21:21 (BST). 21.12.2026: sunrise 08:04, sunset 15:53 (GMT).
let lat = 51.5072, lon = -0.1276
let london = TimeZone(identifier: "Europe/London")!
var failed = 0

func local(_ s: String) -> Date {
    let f = DateFormatter(); f.timeZone = london; f.dateFormat = "yyyy-MM-dd HH:mm"
    return f.date(from: s)!
}
func hm(_ d: Date) -> String { let f = DateFormatter(); f.timeZone = london; f.dateFormat = "HH:mm:ss"; return f.string(from: d) }
func check(_ name: String, _ got: Date, _ want: String, tolerance: Double = 180) {
    let diff = got.timeIntervalSince(local(want))
    let ok = abs(diff) <= tolerance
    if !ok { failed += 1 }
    print("\(ok ? "ok  " : "FAIL") \(name): \(hm(got)), reference \(want.suffix(5)), off by \(Int(diff.rounded())) s")
}
func expect(_ name: String, _ cond: Bool) { if !cond { failed += 1 }; print("\(cond ? "ok  " : "FAIL") \(name)") }

// Sun
for (day, rise, set) in [("2026-06-21", "04:43", "21:21"), ("2026-12-21", "08:04", "15:53")] {
    guard case let .normal(r, s) = Sun.day(at: local("\(day) 12:00"), lat: lat, lon: lon, zone: london) else { failed += 1; print("FAIL \(day): no sunrise"); continue }
    check("London \(day) sunrise", r, "\(day) \(rise)")
    check("London \(day) sunset", s, "\(day) \(set)")
    if case let .normal(r2, _) = Sun.day(at: local("\(day) 00:30"), lat: lat, lon: lon, zone: london) { check("\(day) asked at 00:30", r2, "\(day) \(rise)") }
    if case let .normal(_, s2) = Sun.day(at: local("\(day) 23:30"), lat: lat, lon: lon, zone: london) { check("\(day) asked at 23:30", s2, "\(day) \(set)") }
}
expect("daylight at noon", Sun.isDaylight(at: local("2026-12-21 13:00"), lat: lat, lon: lon, zone: london))
expect("dark after sunset", !Sun.isDaylight(at: local("2026-12-21 16:30"), lat: lat, lon: lon, zone: london))
expect("dark before sunrise", !Sun.isDaylight(at: local("2026-06-21 04:00"), lat: lat, lon: lon, zone: london))
expect("Tromsø 21.06: polar day", Sun.day(at: local("2026-06-21 12:00"), lat: 69.65, lon: 18.96, zone: london) == .polarDay)
expect("Tromsø 21.12: polar night", Sun.day(at: local("2026-12-21 12:00"), lat: 69.65, lon: 18.96, zone: london) == .polarNight)
_ = Sun.isDaylight(at: local("2026-03-20 00:00"), lat: 90, lon: 0, zone: london); expect("the pole at the equinox does not crash", true)

// Place
let tab = "# comment\nGB\t+513030-0000731\tEurope/London\nJP\t+353916+1394441\tAsia/Tokyo\nAR\t-3436-05827\tAmerica/Argentina/Buenos_Aires\n"
let ldn = Place.fromZoneTab(tab, zone: "Europe/London")
expect("zone.tab London", ldn.map { abs($0.lat - 51.508) < 0.01 && abs($0.lon + 0.125) < 0.01 } ?? false)
let ba = Place.fromZoneTab(tab, zone: "America/Argentina/Buenos_Aires")
expect("zone.tab southern and western signs", ba.map { $0.lat < -34 && $0.lon < -58 } ?? false)
expect("unknown zone falls through", Place.fromZoneTab(tab, zone: "Mars/Olympus") == nil)
expect("offset fallback: UTC+9 is 135°E", Place.fromOffset(TimeZone(secondsFromGMT: 9 * 3600)!).lon == 135)
expect("config location wins", Place.current(config: Config(["location": ["lat": 10, "lon": 20]])).source == "config")
expect("system zone.tab is readable", Place.current(config: Config(), zone: london).source == "zone.tab")

// Config
let c = Config(["ui_language": "RU", "theme": "night", "agent_name": " Codex ", "location": ["lat": 200, "lon": 0]])
expect("config fields", c.uiLanguage == "ru" && c.theme == "night" && c.agentName == "Codex")
expect("out-of-range location ignored", c.latitude == nil)
expect("theme from config", ThemeClock.override(arguments: [], environment: [:], config: c) == .night)
expect("argument beats config", ThemeClock.override(arguments: ["--theme", "paper"], environment: [:], config: c) == .paper)

// Strings
expect("Russian by system", Strings.detect(environment: [:], config: Config(), system: ["ru-RU"]).ru)
expect("English by system", !Strings.detect(environment: [:], config: Config(), system: ["en-GB", "ru"]).ru)
expect("SUFLER_LANG wins", Strings.detect(environment: ["SUFLER_LANG": "ru"], config: Config(), system: ["en"]).ru)

// Catalog
let cards = [["title": "A", "group": "Costs", "figures": [["value": "1"]]], ["title": "B", "group": "Sales"],
             ["title": "C"], ["title": "D", "group": "Costs", "parts": ["A", "Z"], "figures": [["value": "2", "unit": "k$", "label": "x"]]]].map(Hint.init)
let groups = Catalog.groups(cards, other: "Other")
expect("groups keep file order, Other last", groups.map(\.name) == ["Costs", "Sales", "Other"])
expect("group members", groups[0].topics.map(\.title) == ["A", "D"])
expect("frequent are cards with figures", Catalog.frequentTopics(cards).map(\.title) == ["A", "D"])
expect("parts skip unknown titles", Catalog.parts(of: cards[3], in: cards).map(\.title) == ["A"])
expect("search by group", Catalog.search("sales", in: cards).map(\.title) == ["B"])
expect("figure label joins unit and caption", Amount.label(cards[3].figures[0]) == "k$ · x")

expect("month amount parsed from value", Hint(["title": "m", "months": [["label": "Jan", "value": "1,234.5"]]]).months[0].amount == 1234.5)
expect("numbers in both notations", Hint.number("1 284,5") == 1284.5 && Hint.number("12%") == 12 && Hint.number("n/a") == 0)

print(failed == 0 ? "ALL CHECKS PASSED" : "FAILED: \(failed)")
exit(failed == 0 ? 0 : 1)
