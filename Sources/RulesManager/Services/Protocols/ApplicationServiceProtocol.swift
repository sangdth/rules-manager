import Foundation

/// Protocol for application tracking operations
protocol ApplicationServiceProtocol: Actor {
    func applyRule(
        projectId: UUID,
        directoryPath: String,
        ruleName: String,
        contentHash: String
    ) async throws -> RuleApplication
    
    func getApplications(for directoryPath: String) async -> [RuleApplication]
    func getApplications(for projectId: UUID) async -> [RuleApplication]
    func findAffectedApplications(ruleName: String) async -> [RuleApplication]
    func updateApplications(_ applications: [RuleApplication], newHash: String) async throws
    func removeApplication(id: UUID) async throws
    func getAllApplications() async -> [RuleApplication]
}

// Conform existing service to protocol
extension ApplicationService: ApplicationServiceProtocol {}

