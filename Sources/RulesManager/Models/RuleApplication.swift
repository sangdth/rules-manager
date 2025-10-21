import Foundation

/// Represents the application of a rule to a directory
struct RuleApplication: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let projectId: UUID
    let directoryPath: String  // Full path to directory
    let ruleName: String       // Name of applied rule
    let appliedHash: String    // Hash at time of application
    let appliedDate: Date
    
    // Not persisted, used for computed property
    var currentRuleHash: String?
    
    /// Computed property to check if this application is outdated
    var isOutdated: Bool {
        guard let currentHash = currentRuleHash else {
            return false
        }
        return appliedHash != currentHash
    }
    
    // Equatable based on id only
    static func == (lhs: RuleApplication, rhs: RuleApplication) -> Bool {
        lhs.id == rhs.id
    }
    
    // Hashable based on id only
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    // Custom coding keys to exclude currentRuleHash from persistence
    enum CodingKeys: String, CodingKey {
        case id, projectId, directoryPath, ruleName, appliedHash, appliedDate
    }
}

