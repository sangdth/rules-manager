import Foundation

/// Protocol for persistence operations
protocol PersistenceServiceProtocol: Actor {
    func save(_ data: TrackingData) async throws
    func load() async throws -> TrackingData
    func getDataPath() -> URL
}

// Conform existing service to protocol
extension PersistenceService: PersistenceServiceProtocol {}

