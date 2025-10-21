import Testing
import Foundation
@testable import RulesManager

@Suite("RulesService Tests")
struct RulesServiceTests {
    
    @Test("Load rules from sources directory")
    func testLoadRules() async throws {
        let sourcesPath = Bundle.module.url(
            forResource: "test-sources",
            withExtension: nil,
            subdirectory: "Fixtures"
        )!.path
        let service = RulesService(
            sourcesPath: sourcesPath,
            fileSystemService: FileSystemService()
        )
        
        let rules = try await service.loadRules()
        
        #expect(rules.count == 2)
        #expect(rules.contains { $0.name == "rule1" })
        #expect(rules.contains { $0.name == "rule2" })
        
        // Verify hashes are calculated
        #expect(rules.allSatisfy { $0.contentHash.count == 64 })
    }
    
    @Test("Get rule by name")
    func testGetRuleByName() async throws {
        let sourcesPath = Bundle.module.url(
            forResource: "test-sources",
            withExtension: nil,
            subdirectory: "Fixtures"
        )!.path
        let service = RulesService(
            sourcesPath: sourcesPath,
            fileSystemService: FileSystemService()
        )
        _ = try await service.loadRules()
        
        let rule = await service.getRule(named: "rule1")
        #expect(rule != nil)
        #expect(rule?.name == "rule1")
        
        let missing = await service.getRule(named: "nonexistent")
        #expect(missing == nil)
    }
    
    @Test("Calculate hash for rule")
    func testCalculateHash() async throws {
        let sourcesPath = Bundle.module.url(
            forResource: "test-sources",
            withExtension: nil,
            subdirectory: "Fixtures"
        )!.path
        let service = RulesService(
            sourcesPath: sourcesPath,
            fileSystemService: FileSystemService()
        )
        let rules = try await service.loadRules()
        let rule = rules.first!
        
        let hash = try await service.calculateHash(for: rule)
        #expect(hash.count == 64)
        #expect(hash == rule.contentHash)
    }
    
    @Test("Detect changes in rules")
    func testDetectChanges() async throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(
            at: tempDir,
            withIntermediateDirectories: true
        )
        defer { try? FileManager.default.removeItem(at: tempDir) }
        
        // Create initial rule file
        let ruleFile = tempDir.appendingPathComponent("test-rule.mdc")
        try "Initial content".write(to: ruleFile, atomically: true, encoding: .utf8)
        
        let service = RulesService(
            sourcesPath: tempDir.path,
            fileSystemService: FileSystemService()
        )
        let initialRules = try await service.loadRules()
        let initialHash = initialRules[0].contentHash
        
        // Modify the rule file
        try "Modified content".write(to: ruleFile, atomically: true, encoding: .utf8)
        
        let changes = try await service.detectChanges()
        
        #expect(changes.count == 1)
        #expect(changes[0].name == "test-rule")
        #expect(changes[0].contentHash != initialHash)
    }
}

