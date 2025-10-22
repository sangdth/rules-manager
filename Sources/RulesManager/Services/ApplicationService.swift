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
    
    /// Detect applied rules by merging filesystem scan with tracking data
    /// Returns dictionary mapping directory paths to detected rules
    func detectAppliedRules(
        projectId: UUID,
        scannedFiles: [String: [String]]
    ) async -> [String: [DetectedAppliedRule]] {
        var result: [String: [DetectedAppliedRule]] = [:]
        
        // Get all tracked applications for this project
        let trackedApps = applications.filter { $0.projectId == projectId }
        
        // Group tracked applications by directory path
        let trackedByPath = Dictionary(grouping: trackedApps, by: { $0.directoryPath })
        
        // Collect all unique directory paths from both sources
        var allPaths = Set(scannedFiles.keys)
        allPaths.formUnion(trackedByPath.keys)
        
        for directoryPath in allPaths {
            var detectedRules: [DetectedAppliedRule] = []
            
            let scannedFileNames = scannedFiles[directoryPath] ?? []
            let trackedApplications = trackedByPath[directoryPath] ?? []
            
            // Create sets for easier comparison
            let scannedSet = Set(scannedFileNames)
            let trackedDict = Dictionary(
                uniqueKeysWithValues: trackedApplications.map { ($0.ruleName + ".mdc", $0) }
            )
            
            // Process scanned files
            for fileName in scannedFileNames {
                if let trackedApp = trackedDict[fileName] {
                    // File exists AND we tracked it -> appliedByUs
                    detectedRules.append(DetectedAppliedRule(
                        fileName: fileName,
                        directoryPath: directoryPath,
                        status: .appliedByUs(trackedApp),
                        fileHash: nil  // Can be populated if needed
                    ))
                } else {
                    // File exists but NOT tracked -> manuallyAdded
                    detectedRules.append(DetectedAppliedRule(
                        fileName: fileName,
                        directoryPath: directoryPath,
                        status: .manuallyAdded(fileName: fileName),
                        fileHash: nil
                    ))
                }
            }
            
            // Process tracked applications that don't have corresponding files
            for (fileName, trackedApp) in trackedDict {
                if !scannedSet.contains(fileName) {
                    // Tracked but file missing -> missing
                    detectedRules.append(DetectedAppliedRule(
                        fileName: fileName,
                        directoryPath: directoryPath,
                        status: .missing(trackedApp),
                        fileHash: nil
                    ))
                }
            }
            
            if !detectedRules.isEmpty {
                result[directoryPath] = detectedRules
            }
        }
        
        return result
    }
}

