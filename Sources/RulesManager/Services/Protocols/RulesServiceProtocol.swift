import Foundation

/// Protocol for rules management operations
protocol RulesServiceProtocol: Actor {
    func loadRules(from sourcesPath: String) async throws -> [Rule]
    func getRule(named: String) async -> Rule?
    func calculateHash(for rule: Rule) async throws -> String
    func detectChanges(in sourcesPath: String) async throws -> [Rule]
}

// Conform existing service to protocol
extension RulesService: RulesServiceProtocol {}

