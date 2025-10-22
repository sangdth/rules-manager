import Testing
import Foundation
@testable import RulesManager

@Suite("TrackingData Model Tests")
struct TrackingDataTests {
    @Test("TrackingData codable round-trip")
    func testTrackingDataCodable() async throws {
        let rule = Rule(
            id: UUID(),
            name: "rule1",
            path: "/path/rule1.mdc",
            contentHash: "hash1",
            lastModified: Date()
        )
        let project = Project(
            id: UUID(),
            name: "Project1",
            path: "/path/project",
            addedDate: Date(),
            ideConfig: .cursor
        )
        let application = RuleApplication(
            id: UUID(),
            projectId: project.id,
            directoryPath: "/path/project/src",
            ruleName: "rule1",
            appliedHash: "hash1",
            appliedDate: Date()
        )
        
        let trackingData = TrackingData(
            rules: [rule],
            projects: [project],
            applications: [application],
            version: "1.0"
        )
        
        let encoded = try JSONEncoder().encode(trackingData)
        let decoded = try JSONDecoder().decode(TrackingData.self, from: encoded)
        
        #expect(decoded.rules.count == 1)
        #expect(decoded.rules[0].id == rule.id)
        #expect(decoded.projects.count == 1)
        #expect(decoded.projects[0].id == project.id)
        #expect(decoded.applications.count == 1)
        #expect(decoded.applications[0].id == application.id)
        #expect(decoded.version == "1.0")
    }
    
    @Test("TrackingData version defaults to 2.0")
    func testVersionDefault() {
        let trackingData = TrackingData(
            rules: [],
            projects: [],
            applications: []
        )
        #expect(trackingData.version == "2.0")
    }
    
    @Test("TrackingData empty initialization")
    func testEmptyInitialization() {
        let trackingData = TrackingData(
            rules: [],
            projects: [],
            applications: []
        )
        #expect(trackingData.rules.isEmpty)
        #expect(trackingData.projects.isEmpty)
        #expect(trackingData.applications.isEmpty)
    }
    
    @Test("TrackingData conforms to Sendable")
    func testTrackingDataSendable() {
        let trackingData = TrackingData(
            rules: [],
            projects: [],
            applications: []
        )
        Task {
            let _ = trackingData  // Should compile without warnings
        }
    }
}

