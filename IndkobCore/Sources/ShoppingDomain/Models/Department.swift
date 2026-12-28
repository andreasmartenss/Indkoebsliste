/// A department in the store. The order of the cases is the order you walk through them.
public enum Department: String, Codable, CaseIterable, Sendable {
    case produce
    case dairy
    case bakery
    case pantry
    case frozen
    case household
}
