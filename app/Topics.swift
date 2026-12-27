import Foundation

/// Groups on the start screen, frequent topics and search. Groups come from the card's `group` field,
/// in the order they first appear in cards.json. Cards without a group go to "Other".
enum Catalog {
    struct Group: Identifiable {
        let name: String
        let topics: [Hint]
        var id: String { name }
    }

    static let frequentCount = 4
    static let searchLimit = 8

    static func groups(_ topics: [Hint], other: String = S.otherGroup) -> [Group] {
        let name = { (t: Hint) in t.group.isEmpty ? other : t.group }
        let order = topics.map(name).reduce(into: [String]()) { list, n in if !list.contains(n) { list.append(n) } }
        let ordered = order.filter { $0 != other } + (order.contains(other) ? [other] : [])
        return ordered.map { n in Group(name: n, topics: topics.filter { name($0) == n }) }
    }

    /// The first cards with a figure, in file order: put the most asked ones first in cards.json.
    static func frequentTopics(_ topics: [Hint]) -> [Hint] {
        Array(topics.filter { !$0.figures.isEmpty }.prefix(frequentCount))
    }

    /// Cards listed in `parts`, if they exist in the file.
    static func parts(of t: Hint, in topics: [Hint]) -> [Hint] {
        t.parts.compactMap { n in topics.first { $0.title == n } }
    }

    static func search(_ query: String, in topics: [Hint]) -> [Hint] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return [] }
        return topics.filter { "\($0.title) \($0.short) \($0.group) \($0.text)".lowercased().contains(q) }
    }
}

/// A figure split for display: big value, unit, caption.
struct Amount {
    let value: String, unit: String, caption: String

    init(_ f: Figure) {
        value = f.value.trimmingCharacters(in: .whitespaces)
        unit = f.unit.trimmingCharacters(in: .whitespaces)
        caption = f.label.trimmingCharacters(in: .whitespaces)
    }

    /// Caption under a secondary figure: "k$ · revenue".
    static func label(_ f: Figure) -> String {
        [f.unit, f.label].map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

extension Hint {
    /// The main figure of a card.
    var hero: Amount? { figures.first.map(Amount.init) }
}
