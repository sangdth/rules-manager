import Testing
import Foundation
@testable import RulesManager

@Suite("Project Model Tests")
struct ProjectTests {
    @Test("Project conforms to Codable")
    func testProjectCodable() async throws {
        let project = Project(
            id: UUID(),
            name: "Test Project",
            path: "/path/to/project",
            addedDate: Date(),
            ideConfig: .cursor
        )
        let encoded = try JSONEncoder().encode(project)
        let decoded = try JSONDecoder().decode(Project.self, from: encoded)
        #expect(decoded.id == project.id)
        #expect(decoded.name == project.name)
        #expect(decoded.path == project.path)
    }
    
    @Test("Project conforms to Sendable")
    func testProjectSendable() {
        let project = Project(
            id: UUID(),
            name: "Test",
            path: "/test",
            addedDate: Date(),
            ideConfig: .cursor
        )
        Task {
            let _ = project  // Should compile without warnings
        }
    }
    
    @Test("Project equality based on id")
    func testProjectEquality() {
        let id = UUID()
        let project1 = Project(
            id: id,
            name: "Project1",
            path: "/path1",
            addedDate: Date(),
            ideConfig: .cursor
        )
        let project2 = Project(
            id: id,
            name: "Project2",
            path: "/path2",
            addedDate: Date(),
            ideConfig: .cursor
        )
        #expect(project1 == project2)
    }
    
    @Test("Project hashable")
    func testProjectHashable() {
        let id = UUID()
        let project1 = Project(
            id: id,
            name: "Project1",
            path: "/path1",
            addedDate: Date(),
            ideConfig: .cursor
        )
        let project2 = Project(
            id: id,
            name: "Project2",
            path: "/path2",
            addedDate: Date(),
            ideConfig: .cursor
        )
        
        var set = Set<Project>()
        set.insert(project1)
        set.insert(project2)
        
        #expect(set.count == 1)
    }
}

