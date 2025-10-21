import Testing
import Foundation
@testable import RulesManager

@Suite("ProjectService Tests")
struct ProjectServiceTests {
    
    @Test("Add project")
    func testAddProject() async throws {
        let service = ProjectService()
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(
            at: tempDir,
            withIntermediateDirectories: true
        )
        defer { try? FileManager.default.removeItem(at: tempDir) }
        
        let project = try await service.addProject(name: "TestProject", path: tempDir.path)
        
        #expect(project.name == "TestProject")
        #expect(project.path == tempDir.path)
        
        let projects = await service.getAllProjects()
        #expect(projects.count == 1)
        #expect(projects[0].id == project.id)
    }
    
    @Test("Reject invalid project path")
    func testRejectInvalidPath() async {
        let service = ProjectService()
        
        await #expect(throws: RulesManagerError.invalidPath) {
            try await service.addProject(name: "Invalid", path: "/nonexistent/path/xyz")
        }
    }
    
    @Test("Remove project")
    func testRemoveProject() async throws {
        let service = ProjectService()
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(
            at: tempDir,
            withIntermediateDirectories: true
        )
        defer { try? FileManager.default.removeItem(at: tempDir) }
        
        let project = try await service.addProject(name: "TestProject", path: tempDir.path)
        try await service.removeProject(id: project.id)
        
        let projects = await service.getAllProjects()
        #expect(projects.isEmpty)
    }
    
    @Test("Index directory structure")
    func testIndexDirectory() async throws {
        let testProjectPath = Bundle.module.url(
            forResource: "test-project",
            withExtension: nil,
            subdirectory: "Fixtures"
        )!.path
        let service = ProjectService()
        
        let tree = try await service.indexDirectory(at: testProjectPath)
        
        #expect(tree.name == "test-project")
        #expect(tree.isDirectory)
        #expect(tree.children.count > 0)
        
        // Verify src directory exists
        let srcNode = tree.children.first { $0.name == "src" }
        #expect(srcNode != nil)
        #expect(srcNode?.children.count == 2)  // components and utils
    }
    
    @Test("Respect gitignore when indexing")
    func testRespectGitignore() async throws {
        let testProjectPath = Bundle.module.url(
            forResource: "test-project",
            withExtension: nil,
            subdirectory: "Fixtures"
        )!.path
        let service = ProjectService()
        
        let tree = try await service.indexDirectory(at: testProjectPath)
        
        // node_modules should be excluded
        let hasNodeModules = tree.children.contains { $0.name == "node_modules" }
        #expect(!hasNodeModules)
        
        // .git should be excluded (if it existed)
        let hasGit = tree.children.contains { $0.name == ".git" }
        #expect(!hasGit)
    }
}

