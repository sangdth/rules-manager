import Foundation

/// Protocol for rules management operations
protocol RulesServiceProtocol: Actor {
    func loadRules() async throws -> [Rule]
    func getRule(named: String) async -> Rule?
    func calculateHash(for rule: Rule) async throws -> String
    func detectChanges() async throws -> [Rule]
}

// Conform existing service to protocol
extension RulesService: RulesServiceProtocol {}

