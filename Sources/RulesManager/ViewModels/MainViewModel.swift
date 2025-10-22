import Foundation
import SwiftUI

/// Main view model for the Rules Manager app
@MainActor
@Observable
class MainViewModel {
    // MARK: - State
    var sourcesPath: String?
    var projects: [Project] = []
    var rules: [Rule] = []
    var selectedProject: Project?
    var directoryTree: DirectoryNode?
    var selectedDirectory: DirectoryNode?
    var detectedAppliedRules: [String: [DetectedAppliedRule]] = [:]
    var affectedApplications: [RuleApplication] = []
    var hasChanges: Bool = false
    var isLoading: Bool = false
    var errorMessage: String?
    
    // MARK: - Services
    private let rulesService: any RulesServiceProtocol
    private let projectService: any ProjectServiceProtocol
    private let applicationService: any ApplicationServiceProtocol
    private let persistenceService: any PersistenceServiceProtocol
    private let fileSystemService: any FileSystemServiceProtocol
    
    // MARK: - Initialization
    init(
        rulesService: any RulesServiceProtocol,
        projectService: any ProjectServiceProtocol,
        applicationService: any ApplicationServiceProtocol,
        persistenceService: any PersistenceServiceProtocol,
        fileSystemService: any FileSystemServiceProtocol
    ) {
        self.rulesService = rulesService
        self.projectService = projectService
        self.applicationService = applicationService
        self.persistenceService = persistenceService
        self.fileSystemService = fileSystemService
    }
    
    // MARK: - Actions
    
    /// Load data on app launch
    func loadData() async {
        isLoading = true
        errorMessage = nil
        
        do {
            // Load persisted data
            let trackingData = try await persistenceService.load()
            
            // Restore sources path
            sourcesPath = trackingData.sourcesPath
            
            // Load rules from sources if path is set
            if let path = sourcesPath {
                rules = try await rulesService.loadRules(from: path)
            }
            
            // Get projects
            projects = await projectService.getAllProjects()
            
            // If we have persisted projects but service is empty, restore them
            if projects.isEmpty && !trackingData.projects.isEmpty {
                for project in trackingData.projects {
                    do {
                        _ = try await projectService.addProject(
                            name: project.name,
                            path: project.path,
                            ideConfig: project.ideConfig
                        )
                    } catch {
                        print("Failed to restore project: \(project.name)")
                    }
                }
                projects = await projectService.getAllProjects()
            }
            
            // Restore last selections or auto-select first project
            if let savedProjectId = trackingData.selectedProjectId,
               let project = projects.first(where: { $0.id == savedProjectId }) {
                await selectProject(project)
                
                // Restore directory selection if saved
                if let savedPath = trackingData.selectedDirectoryPath,
                   let directory = findDirectory(at: savedPath, in: directoryTree) {
                    await selectDirectory(directory)
                }
            } else if let firstProject = projects.first {
                // No saved state, auto-select first project
                await selectProject(firstProject)
            }
            
            isLoading = false
        } catch {
            errorMessage = error.localizedDescription
            isLoading = false
        }
    }
    
    /// Add a new project
    func addProject(
        name: String,
        path: String,
        ideConfig: IDEConfiguration = .cursor
    ) async {
        errorMessage = nil
        
        do {
            let project = try await projectService.addProject(
                name: name,
                path: path,
                ideConfig: ideConfig
            )
            projects = await projectService.getAllProjects()
            
            // Save state
            await saveState()
            
            // Auto-select the new project
            selectedProject = project
            await selectProject(project)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    /// Remove a project
    func removeProject(_ project: Project) async {
        errorMessage = nil
        
        do {
            try await projectService.removeProject(id: project.id)
            projects = await projectService.getAllProjects()
            
            if selectedProject?.id == project.id {
                selectedProject = nil
                directoryTree = nil
                selectedDirectory = nil
            }
            
            await saveState()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    /// Select a project and load its directory tree
    func selectProject(_ project: Project) async {
        selectedProject = project
        errorMessage = nil
        isLoading = true
        
        do {
            // Build directory tree
            let baseTree = try await projectService.indexDirectory(at: project.path)
            
            // Scan filesystem for applied rules
            let scannedFiles = try await fileSystemService.scanAppliedRules(
                in: project.path,
                ideConfig: project.ideConfig
            )
            
            // Detect and merge with tracking
            detectedAppliedRules = await applicationService.detectAppliedRules(
                projectId: project.id,
                scannedFiles: scannedFiles
            )
            
            // Inject detected rules into tree
            directoryTree = injectDetectedRulesIntoTree(baseTree, detected: detectedAppliedRules)
            
            isLoading = false
            
            // Save selection state
            await saveState()
        } catch {
            errorMessage = error.localizedDescription
            isLoading = false
        }
    }
    
    /// Select a directory
    func selectDirectory(_ directory: DirectoryNode) async {
        selectedDirectory = directory
        
        // Save selection state
        await saveState()
    }
    
    /// Apply rules to the selected directory
    func applyRulesToDirectory(_ rulesToApply: [Rule]) async {
        guard let project = selectedProject,
              let directory = selectedDirectory else {
            errorMessage = "No directory selected"
            return
        }
        
        errorMessage = nil
        
        for rule in rulesToApply {
            do {
                // Apply rule
                _ = try await applicationService.applyRule(
                    projectId: project.id,
                    directoryPath: directory.path,
                    ruleName: rule.name,
                    contentHash: rule.contentHash
                )
                
                // Copy rule file to .cursor/rules
                let destPath = directory.path + "/.cursor/rules"
                try await fileSystemService.copyRuleToDirectory(
                    rule: rule,
                    destination: destPath
                )
            } catch {
                errorMessage = "Failed to apply \(rule.name): \(error.localizedDescription)"
                return
            }
        }
        
        // Rebuild directory tree to show new applications
        await selectProject(project)
        
        await saveState()
    }
    
    /// Remove a detected rule
    func removeDetectedRule(_ detectedRule: DetectedAppliedRule) async {
        guard let project = selectedProject else { return }
        
        errorMessage = nil
        
        // Only remove if it was applied by us
        guard case .appliedByUs(let application) = detectedRule.status else {
            return
        }
        
        do {
            try await applicationService.removeApplication(id: application.id)
            
            // Rebuild directory tree to reflect removal
            await selectProject(project)
            
            await saveState()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    /// Confirm apply: batch apply new rules and remove unchecked rules
    func confirmApplyChanges(
        selectedRuleIds: Set<Rule.ID>,
        initialRuleIds: Set<Rule.ID>
    ) async {
        guard let project = selectedProject,
              let directory = selectedDirectory else {
            errorMessage = "No directory selected"
            return
        }
        
        errorMessage = nil
        isLoading = true
        
        // Calculate additions and removals
        let toAdd = selectedRuleIds.subtracting(initialRuleIds)
        let toRemove = initialRuleIds.subtracting(selectedRuleIds)
        
        // Apply new rules
        if !toAdd.isEmpty {
            let rulesToApply = rules.filter { toAdd.contains($0.id) }
            for rule in rulesToApply {
                do {
                    // Apply rule
                    _ = try await applicationService.applyRule(
                        projectId: project.id,
                        directoryPath: directory.path,
                        ruleName: rule.name,
                        contentHash: rule.contentHash
                    )
                    
                    // Copy rule file to IDE rules folder
                    let destPath = directory.path + "/" + project.ideConfig.rulesFolder
                    try await fileSystemService.copyRuleToDirectory(
                        rule: rule,
                        destination: destPath
                    )
                } catch {
                    errorMessage = "Failed to apply \(rule.name): \(error.localizedDescription)"
                    isLoading = false
                    return
                }
            }
        }
        
        // Remove unchecked rules
        if !toRemove.isEmpty {
            let rulesToRemove = rules.filter { toRemove.contains($0.id) }
            for rule in rulesToRemove {
                do {
                    try await removeRuleFromDirectory(rule)
                } catch {
                    errorMessage = "Failed to remove \(rule.name): \(error.localizedDescription)"
                    isLoading = false
                    return
                }
            }
        }
        
        isLoading = false
        
        // Rebuild directory tree to reflect changes
        await selectProject(project)
        
        await saveState()
    }
    
    /// Copy a detected rule from project to source folder
    func copyDetectedRuleToSource(_ detectedRule: DetectedAppliedRule) async {
        guard let project = selectedProject,
              let sourcesPath = sourcesPath else {
            errorMessage = "No sources folder configured"
            return
        }
        
        errorMessage = nil
        
        do {
            // Build source file path
            let sourceFilePath = detectedRule.directoryPath + "/" + project.ideConfig.rulesFolder + "/" + detectedRule.fileName
            
            // Build destination path
            let destFilePath = sourcesPath + "/" + detectedRule.fileName
            
            // Copy file
            try await fileSystemService.copyFile(from: sourceFilePath, to: destFilePath)
            
            // Reload rules to include the newly copied rule
            await refreshRules()
            
            // If this was manually added, now track it
            if case .manuallyAdded = detectedRule.status {
                // Get the newly loaded rule
                let ruleName = detectedRule.fileName.replacingOccurrences(of: ".mdc", with: "")
                if let newRule = await rulesService.getRule(named: ruleName) {
                    // Track it
                    _ = try await applicationService.applyRule(
                        projectId: project.id,
                        directoryPath: detectedRule.directoryPath,
                        ruleName: newRule.name,
                        contentHash: newRule.contentHash
                    )
                }
            }
            
            // Rebuild directory tree
            await selectProject(project)
            
            await saveState()
        } catch {
            errorMessage = "Failed to copy rule to source: \(error.localizedDescription)"
        }
    }
    
    /// Remove a rule from the selected directory (used internally)
    private func removeRuleFromDirectory(_ rule: Rule) async throws {
        guard let project = selectedProject,
              let directory = selectedDirectory else {
            return
        }
        
        // Find the detected rule matching this source rule
        let fileName = rule.name + ".mdc"
        guard let detectedRule = directory.detectedRules.first(where: {
            $0.fileName == fileName || $0.fileName == rule.name
        }) else {
            return
        }
        
        // Handle based on status
        switch detectedRule.status {
        case .appliedByUs(let application):
            // Remove from tracking
            try await applicationService.removeApplication(id: application.id)
            
            // Delete the file
            let filePath = directory.path + "/" + project.ideConfig.rulesFolder + "/" + detectedRule.fileName
            try await fileSystemService.deleteFile(at: filePath)
            
        case .manuallyAdded:
            // Just delete the file (not tracked by us)
            let filePath = directory.path + "/" + project.ideConfig.rulesFolder + "/" + detectedRule.fileName
            try await fileSystemService.deleteFile(at: filePath)
            
        case .missing:
            // Already missing, nothing to do
            break
        }
    }
    
    /// Set sources path
    func setSourcesPath(_ path: String) async {
        sourcesPath = path
        await refreshRules()
        await saveState()
    }
    
    /// Remove sources path
    func removeSourcesPath() async {
        sourcesPath = nil
        rules = []
        hasChanges = false
        affectedApplications = []
        await saveState()
    }
    
    /// Refresh rules and detect changes
    func refreshRules() async {
        guard let path = sourcesPath else {
            errorMessage = "No sources directory configured"
            return
        }
        
        errorMessage = nil
        
        do {
            rules = try await rulesService.loadRules(from: path)
            await detectChanges()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    /// Detect changes in rules
    func detectChanges() async {
        guard let path = sourcesPath else {
            return
        }
        
        do {
            let changes = try await rulesService.detectChanges(in: path)
            
            if changes.isEmpty {
                hasChanges = false
                affectedApplications = []
            } else {
                // Find all affected applications
                var affected: [RuleApplication] = []
                for changedRule in changes {
                    let apps = await applicationService.findAffectedApplications(
                        ruleName: changedRule.name
                    )
                    affected.append(contentsOf: apps)
                }
                
                affectedApplications = affected
                hasChanges = !affected.isEmpty
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    /// Update all affected applications
    func updateAllAffected() async {
        guard !affectedApplications.isEmpty else { return }
        
        errorMessage = nil
        isLoading = true
        
        // Group applications by rule name
        let grouped = Dictionary(grouping: affectedApplications, by: { $0.ruleName })
        
        for (ruleName, apps) in grouped {
            guard let rule = await rulesService.getRule(named: ruleName) else {
                continue
            }
            
            do {
                // Update application records
                try await applicationService.updateApplications(apps, newHash: rule.contentHash)
                
                // Copy updated rules to directories
                for app in apps {
                    let destPath = app.directoryPath + "/.cursor/rules"
                    try await fileSystemService.copyRuleToDirectory(
                        rule: rule,
                        destination: destPath
                    )
                }
            } catch {
                errorMessage = "Failed to update \(ruleName): \(error.localizedDescription)"
                isLoading = false
                return
            }
        }
        
        // Clear affected applications
        affectedApplications = []
        hasChanges = false
        isLoading = false
        
        await saveState()
    }
    
    /// Sync all tracked rule applications across all projects
    func syncAllTrackedRules() async {
        errorMessage = nil
        isLoading = true
        
        // Get all applications across all projects
        let allApplications = await applicationService.getAllApplications()
        
        guard !allApplications.isEmpty else {
            isLoading = false
            return
        }
        
        // Group by rule name for efficient lookup
        let appsByRule = Dictionary(grouping: allApplications, by: { $0.ruleName })
        
        var syncedCount = 0
        var skippedCount = 0
        
        for (ruleName, apps) in appsByRule {
            // Find the current rule in sources
            guard let rule = await rulesService.getRule(named: ruleName) else {
                // Rule no longer exists in sources, skip it
                skippedCount += apps.count
                continue
            }
            
            do {
                // Update all applications for this rule
                try await applicationService.updateApplications(apps, newHash: rule.contentHash)
                
                // Copy updated rule to each directory
                for app in apps {
                    // Find project to get IDE config
                    guard let project = projects.first(where: { $0.id == app.projectId }) else {
                        continue
                    }
                    
                    let destPath = app.directoryPath + "/" + project.ideConfig.rulesFolder
                    try await fileSystemService.copyRuleToDirectory(
                        rule: rule,
                        destination: destPath
                    )
                    syncedCount += 1
                }
            } catch {
                errorMessage = "Failed to sync \(ruleName): \(error.localizedDescription)"
                isLoading = false
                return
            }
        }
        
        isLoading = false
        
        // Refresh current project if one is selected
        if let currentProject = selectedProject {
            await selectProject(currentProject)
        }
        
        await saveState()
        
        // Optional: Show success message or log
        print("Synced \(syncedCount) applications, skipped \(skippedCount)")
    }
    
    // MARK: - Private Methods
    
    /// Inject detected rules into directory tree
    private func injectDetectedRulesIntoTree(
        _ node: DirectoryNode,
        detected: [String: [DetectedAppliedRule]]
    ) -> DirectoryNode {
        // Get detected rules for this node's path
        let nodeDetectedRules = detected[node.path] ?? []
        
        // Recursively process children
        let updatedChildren = node.children.map { child in
            injectDetectedRulesIntoTree(child, detected: detected)
        }
        
        // Create new node with detected rules
        return DirectoryNode(
            id: node.id,
            path: node.path,
            name: node.name,
            children: updatedChildren,
            isDirectory: node.isDirectory,
            detectedRules: nodeDetectedRules
        )
    }
    
    /// Find directory in tree by path
    private func findDirectory(at path: String, in node: DirectoryNode?) -> DirectoryNode? {
        guard let node = node else { return nil }
        if node.path == path { return node }
        for child in node.children {
            if let found = findDirectory(at: path, in: child) {
                return found
            }
        }
        return nil
    }
    
    private func saveState() async {
        let allApplications = await applicationService.getAllApplications()
        
        let trackingData = TrackingData(
            sourcesPath: sourcesPath,
            rules: rules,
            projects: projects,
            applications: allApplications,
            selectedProjectId: selectedProject?.id,
            selectedDirectoryPath: selectedDirectory?.path
        )
        
        do {
            try await persistenceService.save(trackingData)
        } catch {
            print("Failed to save state: \(error)")
        }
    }
}

