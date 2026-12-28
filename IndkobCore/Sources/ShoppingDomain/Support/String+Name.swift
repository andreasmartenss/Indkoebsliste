import Foundation

extension String {
    /// The text without space around it, or `nil` if nothing is left.
    public var trimmedOrNil: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    public var capitalizedFirstLetter: String {
        prefix(1).uppercased() + dropFirst()
    }

    /// The form names are compared in: "Mælk " and "mælk" are the same item.
    var lookupKey: String {
        trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
