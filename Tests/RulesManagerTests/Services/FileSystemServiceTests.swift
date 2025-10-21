import Testing
import Foundation
@testable import RulesManager

@Suite("FileSystemService Tests")
struct FileSystemServiceTests {
    
    @Test("Calculate SHA256 hash for file")
    func testCalculateFileHash() async throws {
        let service = FileSystemService()
        let testFile = Bundle.module.url(
            forResource: "rule1",
            withExtension: "mdc",
            subdirectory: "Fixtures/test-sources"
        )!
        let hash = try await service.calculateFileHash(at: testFile.path)
        #expect(hash.count == 64)  // SHA256 produces 64 hex chars
        
        // Hash should be consistent
        let hash2 = try await service.calculateFileHash(at: testFile.path)
        #expect(hash == hash2)
    }
    
    @Test("Copy rule file to destination")
    func testCopyRuleToDirectory() async throws {
        let service = FileSystemService()
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(
            at: tempDir,
            withIntermediateDirectories: true
        )
        defer { try? FileManager.default.removeItem(at: tempDir) }
        
        let sourceFile = Bundle.module.url(
            forResource: "rule1",
            withExtension: "mdc",
            subdirectory: "Fixtures/test-sources"
        )!
        let rule = Rule(
            id: UUID(),
            name: "rule1",
            path: sourceFile.path,
            contentHash: "hash",
            lastModified: Date()
        )
        
        try await service.copyRuleToDirectory(rule: rule, destination: tempDir.path)
        
        let destFile = tempDir.appendingPathComponent("rule1.mdc")
        #expect(FileManager.default.fileExists(atPath: destFile.path))
        
        // Verify content matches
        let sourceContent = try String(contentsOf: sourceFile)
        let destContent = try String(contentsOf: destFile)
        #expect(sourceContent == destContent)
    }
    
    @Test("Copy creates .cursor/rules directory if not exists")
    func testCopyCreatesDirectory() async throws {
        let service = FileSystemService()
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        
        let sourceFile = Bundle.module.url(
            forResource: "rule1",
            withExtension: "mdc",
            subdirectory: "Fixtures/test-sources"
        )!
        let rule = Rule(
            id: UUID(),
            name: "rule1",
            path: sourceFile.path,
            contentHash: "hash",
            lastModified: Date()
        )
        
        let destPath = tempDir.appendingPathComponent(".cursor/rules").path
        try await service.copyRuleToDirectory(rule: rule, destination: destPath)
        
        let expectedFile = tempDir.appendingPathComponent(".cursor/rules/rule1.mdc")
        #expect(FileManager.default.fileExists(atPath: expectedFile.path))
    }
    
    @Test("Watch directory triggers callback on changes")
    func testWatchDirectory() async throws {
        // Note: File watching tests are integration tests, may be flaky
        actor ChangeDetector {
            private(set) var detected = false
            func setDetected() {
                detected = true
            }
        }
        
        let detector = ChangeDetector()
        let service = FileSystemService()
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(
            at: tempDir,
            withIntermediateDirectories: true
        )
        defer {
            try? FileManager.default.removeItem(at: tempDir)
            Task { await service.stopWatching() }
        }
        
        try await service.watchDirectory(at: tempDir.path) {
            Task { await detector.setDetected() }
        }
        
        // Create a file in the watched directory
        let testFile = tempDir.appendingPathComponent("test.mdc")
        try "test content".write(to: testFile, atomically: true, encoding: .utf8)
        
        // Wait briefly for FSEvents to fire
        try await Task.sleep(for: .milliseconds(500))
        
        let wasDetected = await detector.detected
        #expect(wasDetected)
    }
}

