import Testing
import Foundation
@testable import RulesManager

@Suite("IDEConfiguration Model Tests")
struct IDEConfigurationTests {
    @Test("IDEConfiguration conforms to Codable")
    func testIDEConfigurationCodable() async throws {
        let config = IDEConfiguration(
            name: "Test IDE",
            rulesFolder: ".test/rules",
            fileExtension: ".test"
        )
        
        let encoder = JSONEncoder()
        let encoded = try encoder.encode(config)
        
        let decoder = JSONDecoder()
        let decoded = try decoder.decode(IDEConfiguration.self, from: encoded)
        
        #expect(decoded.name == config.name)
        #expect(decoded.rulesFolder == config.rulesFolder)
        #expect(decoded.fileExtension == config.fileExtension)
    }
    
    @Test("Cursor IDE configuration preset")
    func testCursorPreset() {
        let cursor = IDEConfiguration.cursor
        
        #expect(cursor.name == "Cursor")
        #expect(cursor.rulesFolder == ".cursor/rules")
        #expect(cursor.fileExtension == ".mdc")
    }
    
    @Test("VSCode IDE configuration preset")
    func testVSCodePreset() {
        let vscode = IDEConfiguration.vscode
        
        #expect(vscode.name == "VSCode")
        #expect(vscode.rulesFolder == ".vscode/rules")
        #expect(vscode.fileExtension == ".md")
    }
    
    @Test("IDEConfiguration conforms to Hashable")
    func testIDEConfigurationHashable() {
        let config1 = IDEConfiguration.cursor
        let config2 = IDEConfiguration.cursor
        let config3 = IDEConfiguration.vscode
        
        var set = Set<IDEConfiguration>()
        set.insert(config1)
        set.insert(config2)
        set.insert(config3)
        
        #expect(set.count == 2)
    }
    
    @Test("IDEConfiguration conforms to Sendable")
    func testIDEConfigurationSendable() {
        let config = IDEConfiguration.cursor
        Task {
            let _ = config  // Should compile without warnings
        }
    }
}

