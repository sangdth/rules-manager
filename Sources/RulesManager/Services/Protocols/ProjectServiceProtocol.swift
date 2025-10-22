import Foundation

/// Protocol for project management operations
protocol ProjectServiceProtocol: Actor {
    func addProject(
        name: String,
        path: String,
        ideConfig: IDEConfiguration
    ) async throws -> Project
    func removeProject(id: UUID) async throws
    func getAllProjects() async -> [Project]
    func indexDirectory(at path: String) async throws -> DirectoryNode
}

// Conform existing service to protocol
extension ProjectService: ProjectServiceProtocol {}

