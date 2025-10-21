import Foundation

/// Service for managing rules from sources directory
actor RulesService {
    private var rules: [String: Rule] = [:]  // Dictionary for fast lookup by name
    private let sourcesPath: String
    private let fileSystemService: FileSystemService
    
    init(sourcesPath: String, fileSystemService: FileSystemService) {
        self.sourcesPath = sourcesPath
        self.fileSystemService = fileSystemService
    }
    
    /// Scan sources directory for .mdc files (no parsing, just track)
    func loadRules() async throws -> [Rule] {
        let url = URL(fileURLWithPath: sourcesPath)
        
        guard FileManager.default.fileExists(atPath: sourcesPath) else {
            return []
        }
        
        let contents = try FileManager.default.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        )
        
        // Include both .mdc and .md files
        let mdcFiles = contents.filter { $0.pathExtension == "mdc" || $0.pathExtension == "md" }
        
        var loadedRules: [Rule] = []
        
        for file in mdcFiles {
            let name = file.deletingPathExtension().lastPathComponent
            let hash = try await fileSystemService.calculateFileHash(at: file.path)
            let attributes = try FileManager.default.attributesOfItem(atPath: file.path)
            let lastModified = attributes[.modificationDate] as? Date ?? Date()
            
            let rule = Rule(
                id: UUID(),
                name: name,
                path: file.path,
                contentHash: hash,
                lastModified: lastModified
            )
            
            loadedRules.append(rule)
            rules[name] = rule
        }
        
        return loadedRules
    }
    
    /// Get single rule by name
    func getRule(named: String) async -> Rule? {
        return rules[named]
    }
    
    /// Calculate hash for rule content (treat as opaque file)
    func calculateHash(for rule: Rule) async throws -> String {
        return try await fileSystemService.calculateFileHash(at: rule.path)
    }
    
    /// Detect which rules have changed
    func detectChanges() async throws -> [Rule] {
        // Store old hashes
        let oldRules = rules
        
        // Load current state
        let currentRules = try await loadRules()
        var changedRules: [Rule] = []
        
        for currentRule in currentRules {
            if let oldRule = oldRules[currentRule.name] {
                if currentRule.contentHash != oldRule.contentHash {
                    changedRules.append(currentRule)
                }
            } else {
                // New rule
                changedRules.append(currentRule)
            }
        }
        
        return changedRules
    }
}

