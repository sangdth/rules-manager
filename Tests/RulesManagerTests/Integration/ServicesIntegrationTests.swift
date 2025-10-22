import Testing
import Foundation
@testable import RulesManager

@Suite("Services Integration Tests")
struct ServicesIntegrationTests {
    
    @Test("Full workflow: load rules, create project, apply rule, detect changes, update")
    func testFullWorkflow() async throws {
        // Setup test environment
        let tempSources = FileManager.default.temporaryDirectory
            .appendingPathComponent("sources-\(UUID().uuidString)")
        let tempProject = FileManager.default.temporaryDirectory
            .appendingPathComponent("project-\(UUID().uuidString)")
        let tempData = FileManager.default.temporaryDirectory
            .appendingPathComponent("data-\(UUID().uuidString).json")
        
        try FileManager.default.createDirectory(
            at: tempSources,
            withIntermediateDirectories: true
        )
        try FileManager.default.createDirectory(
            at: tempProject,
            withIntermediateDirectories: true
        )
        
        defer {
            try? FileManager.default.removeItem(at: tempSources)
            try? FileManager.default.removeItem(at: tempProject)
            try? FileManager.default.removeItem(at: tempData)
        }
        
        // Create test rule
        let ruleFile = tempSources.appendingPathComponent("test-rule.mdc")
        try "Initial rule content".write(to: ruleFile, atomically: true, encoding: .utf8)
        
        // Initialize services
        let fileSystemService = FileSystemService()
        let rulesService = RulesService(
            fileSystemService: fileSystemService
        )
        let projectService = ProjectService()
        let applicationService = ApplicationService()
        let persistenceService = PersistenceService(fileURL: tempData)
        
        // Load rules
        let rules = try await rulesService.loadRules(from: tempSources.path)
        #expect(rules.count == 1)
        let rule = rules[0]
        
        // Create project
        let project = try await projectService.addProject(
            name: "TestProject",
            path: tempProject.path
        )
        
        // Apply rule
        let application = try await applicationService.applyRule(
            projectId: project.id,
            directoryPath: tempProject.path,
            ruleName: rule.name,
            contentHash: rule.contentHash
        )
        
        // Copy rule file to project
        let destPath = tempProject.appendingPathComponent(".cursor/rules").path
        try await fileSystemService.copyRuleToDirectory(rule: rule, destination: destPath)
        
        // Verify file copied
        let copiedFile = tempProject.appendingPathComponent(".cursor/rules/test-rule.mdc")
        #expect(FileManager.default.fileExists(atPath: copiedFile.path))
        
        // Save state
        var trackingData = TrackingData(
            rules: rules,
            projects: [project],
            applications: [application]
        )
        try await persistenceService.save(trackingData)
        
        // Modify rule
        try "Modified rule content".write(to: ruleFile, atomically: true, encoding: .utf8)
        
        // Detect changes
        let changes = try await rulesService.detectChanges(in: tempSources.path)
        #expect(changes.count == 1)
        let newHash = changes[0].contentHash
        
        // Find affected
        let affected = await applicationService.findAffectedApplications(ruleName: rule.name)
        #expect(affected.count == 1)
        
        // Update applications
        try await applicationService.updateApplications(affected, newHash: newHash)
        
        // Copy updated rule
        try await fileSystemService.copyRuleToDirectory(rule: changes[0], destination: destPath)
        
        // Verify updated content
        let updatedContent = try String(contentsOf: copiedFile)
        #expect(updatedContent == "Modified rule content")
        
        // Save final state
        trackingData.rules = try await rulesService.loadRules(from: tempSources.path)
        trackingData.applications = await applicationService.getAllApplications()
        try await persistenceService.save(trackingData)
        
        // Load and verify
        let loaded = try await persistenceService.load()
        #expect(loaded.rules[0].contentHash == newHash)
        #expect(loaded.applications[0].appliedHash == newHash)
    }
}

