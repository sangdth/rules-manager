import Foundation

/// Represents a managed project
struct Project: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let name: String        // User-friendly name
    let path: String        // Full path to project directory
    let addedDate: Date
    let ideConfig: IDEConfiguration  // IDE-specific configuration
    
    // Equatable based on id only
    static func == (lhs: Project, rhs: Project) -> Bool {
        lhs.id == rhs.id
    }
    
    // Hashable based on id only
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

