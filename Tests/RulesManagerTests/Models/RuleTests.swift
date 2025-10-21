import Testing
import Foundation
@testable import RulesManager

@Suite("Rule Model Tests")
struct RuleTests {
    @Test("Rule conforms to Codable")
    func testRuleCodable() async throws {
        let rule = Rule(
            id: UUID(),
            name: "test-rule",
            path: "/path/to/test-rule.mdc",
            contentHash: "abc123",
            lastModified: Date()
        )
        let encoded = try JSONEncoder().encode(rule)
        let decoded = try JSONDecoder().decode(Rule.self, from: encoded)
        #expect(decoded.id == rule.id)
        #expect(decoded.name == rule.name)
        #expect(decoded.path == rule.path)
        #expect(decoded.contentHash == rule.contentHash)
    }
    
    @Test("Rule conforms to Sendable")
    func testRuleSendable() {
        // Compile-time check: if this compiles, Sendable works
        let rule = Rule(
            id: UUID(),
            name: "test",
            path: "/test",
            contentHash: "hash",
            lastModified: Date()
        )
        Task {
            let _ = rule  // Should compile without warnings
        }
    }
    
    @Test("Rule equality based on id")
    func testRuleEquality() {
        let id = UUID()
        let rule1 = Rule(
            id: id,
            name: "rule1",
            path: "/path1",
            contentHash: "hash1",
            lastModified: Date()
        )
        let rule2 = Rule(
            id: id,
            name: "rule2",
            path: "/path2",
            contentHash: "hash2",
            lastModified: Date()
        )
        #expect(rule1 == rule2)  // Same id means equal
    }
    
    @Test("Rule hashable")
    func testRuleHashable() {
        let id = UUID()
        let rule1 = Rule(
            id: id,
            name: "rule1",
            path: "/path1",
            contentHash: "hash1",
            lastModified: Date()
        )
        let rule2 = Rule(
            id: id,
            name: "rule2",
            path: "/path2",
            contentHash: "hash2",
            lastModified: Date()
        )
        
        var set = Set<Rule>()
        set.insert(rule1)
        set.insert(rule2)
        
        #expect(set.count == 1)  // Same id means same hash
    }
}

