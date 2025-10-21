import Foundation

/// Errors that can occur in the Rules Manager application
enum RulesManagerError: LocalizedError {
    case projectNotFound
    case ruleNotFound
    case invalidPath
    case fileSystemError(Error)
    case persistenceError(Error)
    case hashCalculationFailed
    case applicationNotFound
    case duplicateApplication
    
    var errorDescription: String? {
        switch self {
        case .projectNotFound:
            return "project not found"
        case .ruleNotFound:
            return "rule not found"
        case .invalidPath:
            return "Invalid file path"
        case .fileSystemError(let error):
            return "File system error: \(error.localizedDescription)"
        case .persistenceError(let error):
            return "Persistence error: \(error.localizedDescription)"
        case .hashCalculationFailed:
            return "Failed to calculate file hash"
        case .applicationNotFound:
            return "Rule application not found"
        case .duplicateApplication:
            return "Rule already applied to this directory"
        }
    }
}

