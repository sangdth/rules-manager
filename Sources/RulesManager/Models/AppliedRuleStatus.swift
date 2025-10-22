import Foundation

/// Status of an applied rule detected in the filesystem
enum AppliedRuleStatus: Hashable, Sendable {
    /// Rule was applied by our tracking system
    case appliedByUs(RuleApplication)
    
    /// Rule file exists but not in our tracking (manually added)
    case manuallyAdded(fileName: String)
    
    /// Tracked in our system but file doesn't exist (orphaned)
    case missing(RuleApplication)
}

