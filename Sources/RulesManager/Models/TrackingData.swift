import Foundation

/// Root persistence model
struct TrackingData: Codable, Sendable {
    var sourcesPath: String?
    var rules: [Rule]
    var projects: [Project]
    var applications: [RuleApplication]
    var version: String
    
    init(
        sourcesPath: String? = nil,
        rules: [Rule] = [],
        projects: [Project] = [],
        applications: [RuleApplication] = [],
        version: String = "1.0"
    ) {
        self.sourcesPath = sourcesPath
        self.rules = rules
        self.projects = projects
        self.applications = applications
        self.version = version
    }
}

