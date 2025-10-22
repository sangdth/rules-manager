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
    
    /// Scan project for applied rules based on IDE configuration
    /// Returns dictionary mapping directory paths to array of rule file names
    func scanAppliedRules(
        in projectPath: String,
        ideConfig: IDEConfiguration
    ) async throws -> [String: [String]] {
        var result: [String: [String]] = [:]
        
        let projectURL = URL(fileURLWithPath: projectPath)
        guard FileManager.default.fileExists(atPath: projectPath) else {
            throw RulesManagerError.invalidPath
        }
        
        // Recursively scan for IDE rules folders
        try await scanDirectory(
            at: projectURL,
            ideConfig: ideConfig,
            result: &result
        )
        
        return result
    }
    
    /// Recursively scan directory for IDE-specific rules folders
    private func scanDirectory(
        at directoryURL: URL,
        ideConfig: IDEConfiguration,
        result: inout [String: [String]]
    ) async throws {
        let fileManager = FileManager.default
        
        // Check if this directory contains the IDE rules folder
        let rulesFolder = directoryURL.appendingPathComponent(ideConfig.rulesFolder)
        if fileManager.fileExists(atPath: rulesFolder.path) {
            // Scan for rule files in this folder
            let ruleFiles = try scanRulesFolder(
                at: rulesFolder,
                fileExtension: ideConfig.fileExtension
            )
            
            if !ruleFiles.isEmpty {
                // Store using the parent directory path (not the rules folder itself)
                result[directoryURL.path] = ruleFiles
            }
        }
        
        // Get subdirectories
        guard let contents = try? fileManager.contentsOfDirectory(
            at: directoryURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else {
            return
        }
        
        // Skip common directories to avoid
        let skipDirs = ["node_modules", ".git", "build", "dist", ".next", "coverage"]
        
        for fileURL in contents {
            let resourceValues = try fileURL.resourceValues(forKeys: [.isDirectoryKey])
            guard let isDirectory = resourceValues.isDirectory, isDirectory else {
                continue
            }
            
            // Skip ignored directories
            if skipDirs.contains(fileURL.lastPathComponent) {
                continue
            }
            
            // Skip the IDE rules folders themselves
            if fileURL.lastPathComponent == ideConfig.rulesFolder.components(separatedBy: "/").last {
                continue
            }
            
            // Recursively scan subdirectory
            try await scanDirectory(at: fileURL, ideConfig: ideConfig, result: &result)
        }
    }
    
    /// Scan rules folder for files with specific extension
    private func scanRulesFolder(
        at folderURL: URL,
        fileExtension: String
    ) throws -> [String] {
        let fileManager = FileManager.default
        
        guard let contents = try? fileManager.contentsOfDirectory(
            at: folderURL,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }
        
        return contents
            .filter { $0.pathExtension == fileExtension.trimmingCharacters(in: ["."]) }
            .map { $0.lastPathComponent }
    }
    
    /// Delete a file at the specified path
    func deleteFile(at path: String) async throws {
        let url = URL(fileURLWithPath: path)
        
        guard FileManager.default.fileExists(atPath: path) else {
            throw RulesManagerError.invalidPath
        }
        
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            throw RulesManagerError.fileSystemError(error)
        }
    }
    
    /// Copy a file from source to destination
    func copyFile(from sourcePath: String, to destinationPath: String) async throws {
        let sourceURL = URL(fileURLWithPath: sourcePath)
        let destURL = URL(fileURLWithPath: destinationPath)
        
        guard FileManager.default.fileExists(atPath: sourcePath) else {
            throw RulesManagerError.invalidPath
        }
        
        // Create destination directory if needed
        let destDirectory = destURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(
            at: destDirectory,
            withIntermediateDirectories: true
        )
        
        // Remove existing file if present
        if FileManager.default.fileExists(atPath: destinationPath) {
            try FileManager.default.removeItem(at: destURL)
        }
        
        do {
            try FileManager.default.copyItem(at: sourceURL, to: destURL)
        } catch {
            throw RulesManagerError.fileSystemError(error)
        }
    }
}

