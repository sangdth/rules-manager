import Foundation

/// Service for persisting tracking data to JSON
actor PersistenceService {
    private let fileURL: URL
    
    init(fileURL: URL? = nil) {
        if let fileURL = fileURL {
            self.fileURL = fileURL
        } else {
            // Default to Application Support directory
            let appSupport = FileManager.default.urls(
                for: .applicationSupportDirectory,
                in: .userDomainMask
            ).first!
            let rulesManagerDir = appSupport.appendingPathComponent("RulesManager")
            
            // Create directory if it doesn't exist
            try? FileManager.default.createDirectory(
                at: rulesManagerDir,
                withIntermediateDirectories: true
            )
            
            self.fileURL = rulesManagerDir.appendingPathComponent("tracking-data.json")
        }
    }
    
    /// Save tracking data to JSON file
    func save(_ data: TrackingData) async throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        
        do {
            let jsonData = try encoder.encode(data)
            
            // Atomic write: write to temp file, then move
            let tempFile = fileURL.deletingLastPathComponent()
                .appendingPathComponent(UUID().uuidString)
                .appendingPathExtension("tmp")
            
            try jsonData.write(to: tempFile, options: .atomic)
            
            // Remove old file if exists
            if FileManager.default.fileExists(atPath: fileURL.path) {
                try FileManager.default.removeItem(at: fileURL)
            }
            
            // Move temp file to final location
            try FileManager.default.moveItem(at: tempFile, to: fileURL)
        } catch {
            throw RulesManagerError.persistenceError(error)
        }
    }
    
    /// Load tracking data from JSON file
    func load() async throws -> TrackingData {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            // Return empty data if file doesn't exist
            return TrackingData()
        }
        
        do {
            let jsonData = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            
            // Try to decode as current version first
            if let trackingData = try? decoder.decode(TrackingData.self, from: jsonData) {
                return trackingData
            }
            
            // If that fails, try migration from v1.0
            return try migrateFromV1(jsonData: jsonData, decoder: decoder)
        } catch {
            throw RulesManagerError.persistenceError(error)
        }
    }
    
    /// Migrate from v1.0 format (projects without IDE config)
    private func migrateFromV1(jsonData: Data, decoder: JSONDecoder) throws -> TrackingData {
        // Define v1.0 project structure
        struct ProjectV1: Codable {
            let id: UUID
            let name: String
            let path: String
            let addedDate: Date
        }
        
        struct TrackingDataV1: Codable {
            var sourcesPath: String?
            var rules: [Rule]
            var projects: [ProjectV1]
            var applications: [RuleApplication]
            var selectedProjectId: UUID?
            var selectedDirectoryPath: String?
            var version: String
        }
        
        let oldData = try decoder.decode(TrackingDataV1.self, from: jsonData)
        
        // Migrate projects to v2.0 with default Cursor IDE config
        let migratedProjects = oldData.projects.map { oldProject in
            Project(
                id: oldProject.id,
                name: oldProject.name,
                path: oldProject.path,
                addedDate: oldProject.addedDate,
                ideConfig: .cursor  // Default to Cursor
            )
        }
        
        return TrackingData(
            sourcesPath: oldData.sourcesPath,
            rules: oldData.rules,
            projects: migratedProjects,
            applications: oldData.applications,
            selectedProjectId: oldData.selectedProjectId,
            selectedDirectoryPath: oldData.selectedDirectoryPath,
            version: "2.0"
        )
    }
    
    /// Get the path to the data file
    func getDataPath() -> URL {
        return fileURL
    }
}

