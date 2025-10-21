import Testing
import Foundation
@testable import RulesManager

@Suite("RuleApplication Model Tests")
struct RuleApplicationTests {
    @Test("RuleApplication conforms to Codable")
    func testRuleApplicationCodable() async throws {
        let app = RuleApplication(
            id: UUID(),
            projectId: UUID(),
            directoryPath: "/test/project/src",
            ruleName: "rule1",
            appliedHash: "abc123",
            appliedDate: Date()
        )
        let encoded = try JSONEncoder().encode(app)
        let decoded = try JSONDecoder().decode(RuleApplication.self, from: encoded)
        #expect(decoded.id == app.id)
        #expect(decoded.projectId == app.projectId)
        #expect(decoded.directoryPath == app.directoryPath)
        #expect(decoded.ruleName == app.ruleName)
        #expect(decoded.appliedHash == app.appliedHash)
    }
    
    @Test("RuleApplication conforms to Sendable")
    func testRuleApplicationSendable() {
        let app = RuleApplication(
            id: UUID(),
            projectId: UUID(),
            directoryPath: "/test",
            ruleName: "rule1",
            appliedHash: "hash",
            appliedDate: Date()
        )
        Task {
            let _ = app  // Should compile without warnings
        }
    }
    
    @Test("RuleApplication equality based on id")
    func testRuleApplicationEquality() {
        let id = UUID()
        let app1 = RuleApplication(
            id: id,
            projectId: UUID(),
            directoryPath: "/test1",
            ruleName: "rule1",
            appliedHash: "hash1",
            appliedDate: Date()
        )
        let app2 = RuleApplication(
            id: id,
            projectId: UUID(),
            directoryPath: "/test2",
            ruleName: "rule2",
            appliedHash: "hash2",
            appliedDate: Date()
        )
        #expect(app1 == app2)
    }
    
    @Test("RuleApplication hashable")
    func testRuleApplicationHashable() {
        let id = UUID()
        let app1 = RuleApplication(
            id: id,
            projectId: UUID(),
            directoryPath: "/test1",
            ruleName: "rule1",
            appliedHash: "hash1",
            appliedDate: Date()
        )
        let app2 = RuleApplication(
            id: id,
            projectId: UUID(),
            directoryPath: "/test2",
            ruleName: "rule2",
            appliedHash: "hash2",
            appliedDate: Date()
        )
        
        var set = Set<RuleApplication>()
        set.insert(app1)
        set.insert(app2)
        
        #expect(set.count == 1)
    }
    
    @Test("isOutdated computed property")
    func testIsOutdated() {
        let appUpToDate = RuleApplication(
            id: UUID(),
            projectId: UUID(),
            directoryPath: "/test",
            ruleName: "rule1",
            appliedHash: "currenthash",
            appliedDate: Date(),
            currentRuleHash: "currenthash"
        )
        #expect(appUpToDate.isOutdated == false)
        
        let appOutdated = RuleApplication(
            id: UUID(),
            projectId: UUID(),
            directoryPath: "/test",
            ruleName: "rule1",
            appliedHash: "oldhash",
            appliedDate: Date(),
            currentRuleHash: "newhash"
        )
        #expect(appOutdated.isOutdated == true)
    }
}

