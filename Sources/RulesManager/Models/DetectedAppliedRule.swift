import Foundation

/// Represents a rule detected as applied in a project directory
struct DetectedAppliedRule: Identifiable, Hashable, Sendable {
    let id: UUID
    let fileName: String
    let directoryPath: String
    let status: AppliedRuleStatus
    let fileHash: String?  // Hash of actual file content (nil for missing files)
    
    init(
        id: UUID = UUID(),
        fileName: String,
        directoryPath: String,
        status: AppliedRuleStatus,
        fileHash: String? = nil
    ) {
        self.id = id
        self.fileName = fileName
        self.directoryPath = directoryPath
        self.status = status
        self.fileHash = fileHash
    }
}

