import Foundation

/// Service for managing rule applications
actor ApplicationService {
    private var applications: [RuleApplication] = []
    
    /// Apply rule to directory
    func applyRule(
        projectId: UUID,
        directoryPath: String,
        ruleName: String,
        contentHash: String
    ) async throws -> RuleApplication {
        // Check for duplicates
        let exists = applications.contains {
            $0.projectId == projectId &&
            $0.directoryPath == directoryPath &&
            $0.ruleName == ruleName
        }
        
        if exists {
            throw RulesManagerError.duplicateApplication
        }
        
        let application = RuleApplication(
            id: UUID(),
            projectId: projectId,
            directoryPath: directoryPath,
            ruleName: ruleName,
            appliedHash: contentHash,
            appliedDate: Date()
        )
        
        applications.append(application)
        return application
    }
    
    /// Get applications for a directory
    func getApplications(for directoryPath: String) async -> [RuleApplication] {
        return applications.filter { $0.directoryPath == directoryPath }
    }
    
    /// Get applications for a project
    func getApplications(for projectId: UUID) async -> [RuleApplication] {
        return applications.filter { $0.projectId == projectId }
    }
    
    /// Find affected applications when rule changes
    func findAffectedApplications(ruleName: String) async -> [RuleApplication] {
        return applications.filter { $0.ruleName == ruleName }
    }
    
    /// Update outdated applications
    func updateApplications(
        _ applicationsToUpdate: [RuleApplication],
        newHash: String
    ) async throws {
        for app in applicationsToUpdate {
            guard let index = applications.firstIndex(where: { $0.id == app.id }) else {
                throw RulesManagerError.applicationNotFound
            }
            
            // Create updated application
            let updated = RuleApplication(
                id: app.id,
                projectId: app.projectId,
                directoryPath: app.directoryPath,
                ruleName: app.ruleName,
                appliedHash: newHash,
                appliedDate: Date()
            )
            
            applications[index] = updated
        }
    }
    
    /// Remove application
    func removeApplication(id: UUID) async throws {
        guard let index = applications.firstIndex(where: { $0.id == id }) else {
            throw RulesManagerError.applicationNotFound
        }
        applications.remove(at: index)
    }
    
    /// Get all applications
    func getAllApplications() async -> [RuleApplication] {
        return applications
    }
}

