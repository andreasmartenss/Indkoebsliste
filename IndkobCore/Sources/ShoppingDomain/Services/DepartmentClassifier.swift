/// Guesses which department an item is in from its name.
public protocol DepartmentClassifier: Sendable {
    /// Returns `nil` when the name isn't recognised.
    func department(forItemNamed name: String) -> Department?
}

/// Matches Danish keywords.
///
/// Danish joins words together, so a keyword can be part of a longer word
/// ("skæreost"). The longest match wins, which keeps "toastbrød" away from "ost".
/// Short keywords have to start or end a word, so "is" isn't found inside "radiser".
public struct KeywordDepartmentClassifier: DepartmentClassifier {
    private static let shortKeywordLength = 3

    private let keywords: [Department: [String]]

    public init(keywords: [Department: [String]] = Self.danishKeywords) {
        self.keywords = keywords
    }

    public func department(forItemNamed name: String) -> Department? {
        let words = name.lowercased().split { !$0.isLetter }.map(String.init)
        let phrase = words.joined(separator: " ")

        var best: (department: Department, length: Int)?
        for department in Department.allCases {
            for keyword in keywords[department, default: []]
            where keyword.count > (best?.length ?? 0) && matches(keyword, phrase: phrase, words: words) {
                best = (department, keyword.count)
            }
        }
        return best?.department
    }

    private func matches(_ keyword: String, phrase: String, words: [String]) -> Bool {
        guard keyword.count <= Self.shortKeywordLength else { return phrase.contains(keyword) }
        return words.contains { $0.hasPrefix(keyword) || $0.hasSuffix(keyword) }
    }
}

extension KeywordDepartmentClassifier {
    public static let danishKeywords: [Department: [String]] = [
        .produce: [
            "agurk", "ananas", "appelsin", "asparges", "aubergine", "avocado", "banan", "basilikum",
            "blomkål", "broccoli", "bær", "champignon", "citron", "drue", "gulerod", "gulerødder",
            "ingefær", "kartof", "kål", "lime", "løg", "mango", "melon", "peberfrugt", "persille",
            "porre", "pære", "radise", "salat", "spinat", "squash", "tomat", "æble"
        ],
        .dairy: [
            "creme fraiche", "fløde", "hytteost", "kefir", "mælk", "ost", "pålæg", "skyr",
            "smør", "yoghurt", "æg"
        ],
        .bakery: [
            "baguette", "bolle", "brød", "croissant", "kage", "knækbrød", "pitabrød", "rundstykke",
            "toastbrød", "tortilla"
        ],
        .pantry: [
            "bønner", "chips", "chokolade", "hakkede tomat", "havregryn", "kaffe", "ketchup",
            "kikærter", "kokosmælk", "krydderi", "linser", "marmelade", "mel", "nødder", "olie",
            "pasta", "peanutbutter", "ris", "salt", "sodavand", "spaghetti", "sukker", "te",
            "tomatpuré", "tun", "vin", "øl"
        ],
        .frozen: ["dybfrost", "flødeis", "fromage", "frost", "frossen", "frosne", "is", "isterninger"],
        .household: [
            "affaldspose", "bagepapir", "ble", "køkkenrulle", "opvask", "rengøring", "shampoo",
            "stanniol", "sæbe", "tandpasta", "toiletpapir", "vaskemiddel", "vaskepulver"
        ]
    ]
}
