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
            return try decoder.decode(TrackingData.self, from: jsonData)
        } catch {
            throw RulesManagerError.persistenceError(error)
        }
    }
    
    /// Get the path to the data file
    func getDataPath() -> URL {
        return fileURL
    }
}

