import Testing
import Foundation
@testable import RulesManager

@Suite("PersistenceService Tests")
struct PersistenceServiceTests {
    
    @Test("Save and load tracking data")
    func testSaveAndLoad() async throws {
        let tempFile = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: tempFile) }
        
        let service = PersistenceService(fileURL: tempFile)
        
        let trackingData = TrackingData(
            rules: [Rule(
                id: UUID(),
                name: "rule1",
                path: "/path",
                contentHash: "hash",
                lastModified: Date()
            )],
            projects: [Project(
                id: UUID(),
                name: "Project1",
                path: "/project",
                addedDate: Date(),
                ideConfig: .cursor
            )],
            applications: []
        )
        
        try await service.save(trackingData)
        
        #expect(FileManager.default.fileExists(atPath: tempFile.path))
        
        let loaded = try await service.load()
        #expect(loaded.rules.count == 1)
        #expect(loaded.rules[0].name == "rule1")
        #expect(loaded.projects.count == 1)
        #expect(loaded.version == "2.0")
    }
    
    @Test("Load returns empty data when file doesn't exist")
    func testLoadEmpty() async throws {
        let tempFile = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        
        let service = PersistenceService(fileURL: tempFile)
        let loaded = try await service.load()
        
        #expect(loaded.rules.isEmpty)
        #expect(loaded.projects.isEmpty)
        #expect(loaded.applications.isEmpty)
    }
    
    @Test("Save uses atomic write")
    func testAtomicWrite() async throws {
        let tempFile = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: tempFile) }
        
        let service = PersistenceService(fileURL: tempFile)
        let trackingData = TrackingData(rules: [], projects: [], applications: [])
        
        // First write
        try await service.save(trackingData)
        let attrs1 = try FileManager.default.attributesOfItem(atPath: tempFile.path)
        let inode1 = attrs1[.systemFileNumber] as? UInt64
        
        // Second write (should replace atomically)
        try await service.save(trackingData)
        let attrs2 = try FileManager.default.attributesOfItem(atPath: tempFile.path)
        let inode2 = attrs2[.systemFileNumber] as? UInt64
        
        // On atomic write, inode should change (new file replaced old)
        #expect(inode1 != inode2)
    }
    
    @Test("getDataPath returns correct Application Support location")
    func testGetDataPath() async {
        let service = PersistenceService()
        let path = await service.getDataPath()
        #expect(path.path.contains("Library/Application Support/RulesManager"))
    }
}

