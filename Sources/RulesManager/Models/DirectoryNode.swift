import Foundation

/// Represents a directory within a project
struct DirectoryNode: Identifiable, Hashable, Sendable {
    let id: UUID
    let path: String        // Full path
    let name: String        // Directory name
    let children: [DirectoryNode]
    let isDirectory: Bool
    let detectedRules: [DetectedAppliedRule]
    
    // Equatable based on id only
    static func == (lhs: DirectoryNode, rhs: DirectoryNode) -> Bool {
        lhs.id == rhs.id
    }
    
    // Hashable based on id only
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    /// Find a node by path in the tree
    func find(path: String) -> DirectoryNode? {
        if self.path == path {
            return self
        }
        
        for child in children {
            if let found = child.find(path: path) {
                return found
            }
        }
        
        return nil
    }
}

