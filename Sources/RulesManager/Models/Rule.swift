import Foundation

/// Represents a rule file from ./sources directory
struct Rule: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let name: String        // Filename without extension
    let path: String        // Full path to .mdc file
    let contentHash: String // SHA256 hash for change detection
    let lastModified: Date
    
    // Equatable based on id only
    static func == (lhs: Rule, rhs: Rule) -> Bool {
        lhs.id == rhs.id
    }
    
    // Hashable based on id only
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

