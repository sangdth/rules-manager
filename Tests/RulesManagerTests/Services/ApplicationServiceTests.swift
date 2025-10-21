import Testing
import Foundation
@testable import RulesManager

@Suite("ApplicationService Tests")
struct ApplicationServiceTests {
    
    @Test("Apply rule to directory")
    func testApplyRule() async throws {
        let service = ApplicationService()
        let projectId = UUID()
        
        let app = try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/src",
            ruleName: "rule1",
            contentHash: "abc123"
        )
        
        #expect(app.projectId == projectId)
        #expect(app.directoryPath == "/test/project/src")
        #expect(app.ruleName == "rule1")
        #expect(app.appliedHash == "abc123")
    }
    
    @Test("Get applications for directory")
    func testGetApplicationsForDirectory() async throws {
        let service = ApplicationService()
        let projectId = UUID()
        
        try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/src",
            ruleName: "rule1",
            contentHash: "hash1"
        )
        try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/src",
            ruleName: "rule2",
            contentHash: "hash2"
        )
        
        let apps = await service.getApplications(for: "/test/project/src")
        
        #expect(apps.count == 2)
        #expect(apps.map { $0.ruleName }.sorted() == ["rule1", "rule2"])
    }
    
    @Test("Prevent duplicate application")
    func testPreventDuplicate() async throws {
        let service = ApplicationService()
        let projectId = UUID()
        
        try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/src",
            ruleName: "rule1",
            contentHash: "hash1"
        )
        
        // Applying same rule to same directory should throw
        await #expect(throws: RulesManagerError.duplicateApplication) {
            try await service.applyRule(
                projectId: projectId,
                directoryPath: "/test/project/src",
                ruleName: "rule1",
                contentHash: "hash1"
            )
        }
    }
    
    @Test("Find affected applications")
    func testFindAffectedApplications() async throws {
        let service = ApplicationService()
        let projectId = UUID()
        
        try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/src",
            ruleName: "rule1",
            contentHash: "oldhash"
        )
        try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/lib",
            ruleName: "rule1",
            contentHash: "oldhash"
        )
        try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/lib",
            ruleName: "rule2",
            contentHash: "hash2"
        )
        
        let affected = await service.findAffectedApplications(ruleName: "rule1")
        
        #expect(affected.count == 2)
        #expect(affected.allSatisfy { $0.ruleName == "rule1" })
    }
    
    @Test("Update applications")
    func testUpdateApplications() async throws {
        let service = ApplicationService()
        let projectId = UUID()
        
        let app = try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/src",
            ruleName: "rule1",
            contentHash: "oldhash"
        )
        
        try await service.updateApplications([app], newHash: "newhash")
        
        let updated = await service.getApplications(for: "/test/project/src")
        #expect(updated[0].appliedHash == "newhash")
    }
    
    @Test("Remove application")
    func testRemoveApplication() async throws {
        let service = ApplicationService()
        let projectId = UUID()
        
        let app = try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/src",
            ruleName: "rule1",
            contentHash: "hash1"
        )
        
        try await service.removeApplication(id: app.id)
        
        let apps = await service.getApplications(for: "/test/project/src")
        #expect(apps.isEmpty)
    }
    
    @Test("Get all applications")
    func testGetAllApplications() async throws {
        let service = ApplicationService()
        let projectId = UUID()
        
        try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/src",
            ruleName: "rule1",
            contentHash: "hash1"
        )
        try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/lib",
            ruleName: "rule2",
            contentHash: "hash2"
        )
        
        let all = await service.getAllApplications()
        #expect(all.count == 2)
    }
}

