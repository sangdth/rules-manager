import Foundation

/// Protocol for file system operations
protocol FileSystemServiceProtocol: Actor {
    func calculateFileHash(at path: String) async throws -> String
    func copyRuleToDirectory(rule: Rule, destination: String) async throws
    func watchDirectory(at path: String, onChange: @Sendable @escaping () -> Void) async throws
    func stopWatching() async
    func scanAppliedRules(
        in projectPath: String,
        ideConfig: IDEConfiguration
    ) async throws -> [String: [String]]
}

// Conform existing service to protocol
extension FileSystemService: FileSystemServiceProtocol {}

