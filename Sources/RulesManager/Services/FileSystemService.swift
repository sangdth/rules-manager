import Foundation
import CryptoKit

/// Service for file system operations
actor FileSystemService {
    private var watcherTask: Task<Void, Never>?
    
    /// Calculate SHA256 hash for a file
    func calculateFileHash(at path: String) async throws -> String {
        let url = URL(fileURLWithPath: path)
        
        guard let fileData = try? Data(contentsOf: url) else {
            throw RulesManagerError.hashCalculationFailed
        }
        
        let hash = SHA256.hash(data: fileData)
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }
    
    /// Copy rule file to destination directory
    func copyRuleToDirectory(rule: Rule, destination: String) async throws {
        let destinationURL = URL(fileURLWithPath: destination)
        let sourceURL = URL(fileURLWithPath: rule.path)
        
        // Create destination directory if it doesn't exist
        try FileManager.default.createDirectory(
            at: destinationURL,
            withIntermediateDirectories: true
        )
        
        // Copy file
        let fileName = "\(rule.name).mdc"
        let destFile = destinationURL.appendingPathComponent(fileName)
        
        // Remove existing file if present
        if FileManager.default.fileExists(atPath: destFile.path) {
            try FileManager.default.removeItem(at: destFile)
        }
        
        do {
            try FileManager.default.copyItem(at: sourceURL, to: destFile)
        } catch {
            throw RulesManagerError.fileSystemError(error)
        }
    }
    
    /// Watch directory for changes using FSEvents
    func watchDirectory(
        at path: String,
        onChange: @Sendable @escaping () -> Void
    ) async throws {
        // Stop existing watcher if any
        await stopWatching()
        
        // Create new watcher task
        watcherTask = Task {
            let fileDescriptor = open(path, O_EVTONLY)
            guard fileDescriptor >= 0 else { return }
            defer { close(fileDescriptor) }
            
            let source = DispatchSource.makeFileSystemObjectSource(
                fileDescriptor: fileDescriptor,
                eventMask: [.write, .extend, .delete, .rename],
                queue: DispatchQueue.global()
            )
            
            source.setEventHandler {
                onChange()
            }
            
            source.resume()
            
            // Keep task alive
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                // Never resume - keeps watching until cancelled
            }
        }
    }
    
    /// Stop watching directory
    func stopWatching() async {
        watcherTask?.cancel()
        watcherTask = nil
    }
}

