import Testing
import Foundation
@testable import RulesManager

@Suite("DetectedAppliedRule Model Tests")
struct DetectedAppliedRuleTests {
    @Test("DetectedAppliedRule with appliedByUs status")
    func testAppliedByUsStatus() {
        let application = RuleApplication(
            id: UUID(),
            projectId: UUID(),
            directoryPath: "/test/project",
            ruleName: "test-rule",
            appliedHash: "hash123",
            appliedDate: Date()
        )
        
        let detected = DetectedAppliedRule(
            fileName: "test-rule.mdc",
            directoryPath: "/test/project",
            status: .appliedByUs(application),
            fileHash: "hash123"
        )
        
        #expect(detected.fileName == "test-rule.mdc")
        #expect(detected.directoryPath == "/test/project")
        #expect(detected.fileHash == "hash123")
        
        if case .appliedByUs(let app) = detected.status {
            #expect(app.id == application.id)
        } else {
            Issue.record("Expected appliedByUs status")
        }
    }
    
    @Test("DetectedAppliedRule with manuallyAdded status")
    func testManuallyAddedStatus() {
        let detected = DetectedAppliedRule(
            fileName: "manual-rule.mdc",
            directoryPath: "/test/project",
            status: .manuallyAdded(fileName: "manual-rule.mdc"),
            fileHash: "hash456"
        )
        
        if case .manuallyAdded(let fileName) = detected.status {
            #expect(fileName == "manual-rule.mdc")
        } else {
            Issue.record("Expected manuallyAdded status")
        }
    }
    
    @Test("DetectedAppliedRule with missing status")
    func testMissingStatus() {
        let application = RuleApplication(
            id: UUID(),
            projectId: UUID(),
            directoryPath: "/test/project",
            ruleName: "missing-rule",
            appliedHash: "oldhash",
            appliedDate: Date()
        )
        
        let detected = DetectedAppliedRule(
            fileName: "missing-rule.mdc",
            directoryPath: "/test/project",
            status: .missing(application),
            fileHash: nil
        )
        
        #expect(detected.fileHash == nil)
        
        if case .missing(let app) = detected.status {
            #expect(app.id == application.id)
        } else {
            Issue.record("Expected missing status")
        }
    }
    
    @Test("DetectedAppliedRule conforms to Identifiable")
    func testIdentifiable() {
        let detected1 = DetectedAppliedRule(
            fileName: "test.mdc",
            directoryPath: "/test",
            status: .manuallyAdded(fileName: "test.mdc")
        )
        let detected2 = DetectedAppliedRule(
            fileName: "test.mdc",
            directoryPath: "/test",
            status: .manuallyAdded(fileName: "test.mdc")
        )
        
        #expect(detected1.id != detected2.id)
    }
    
    @Test("DetectedAppliedRule conforms to Sendable")
    func testSendable() {
        let detected = DetectedAppliedRule(
            fileName: "test.mdc",
            directoryPath: "/test",
            status: .manuallyAdded(fileName: "test.mdc")
        )
        Task {
            let _ = detected  // Should compile without warnings
        }
    }
}

