import Foundation

/// Service for managing projects
actor ProjectService {
    private var projects: [Project] = []
    
    /// Add new project
    func addProject(
        name: String,
        path: String,
        ideConfig: IDEConfiguration = .cursor
    ) async throws -> Project {
        // Validate path exists
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory),
              isDirectory.boolValue else {
            throw RulesManagerError.invalidPath
        }
        
        let project = Project(
            id: UUID(),
            name: name,
            path: path,
            addedDate: Date(),
            ideConfig: ideConfig
        )
        
        projects.append(project)
        return project
    }
    
    /// Remove project
    func removeProject(id: UUID) async throws {
        guard let index = projects.firstIndex(where: { $0.id == id }) else {
            throw RulesManagerError.projectNotFound
        }
        projects.remove(at: index)
    }
    
    /// Get all projects
    func getAllProjects() async -> [Project] {
        return projects
    }
    
    /// Index directory structure (recursive with .gitignore support)
    func indexDirectory(at path: String) async throws -> DirectoryNode {
        let url = URL(fileURLWithPath: path)
        let name = url.lastPathComponent
        
        // Load .gitignore patterns if they exist
        let gitignorePatterns = loadGitignorePatterns(at: path)
        
        return try buildDirectoryTree(
            at: url,
            name: name,
            ignorePatterns: gitignorePatterns
        )
    }
    
    private func loadGitignorePatterns(at path: String) -> [String] {
        let gitignorePath = URL(fileURLWithPath: path)
            .appendingPathComponent(".gitignore")
        
        guard let content = try? String(contentsOf: gitignorePath, encoding: .utf8) else {
            return []
        }
        
        return content
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.hasPrefix("#") }
    }
    
    private func buildDirectoryTree(
        at url: URL,
        name: String,
        ignorePatterns: [String]
    ) throws -> DirectoryNode {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(
            atPath: url.path,
            isDirectory: &isDirectory
        ) else {
            throw RulesManagerError.invalidPath
        }
        
        // If it's not a directory, return a file node
        if !isDirectory.boolValue {
            return DirectoryNode(
                id: UUID(),
                path: url.path,
                name: name,
                children: [],
                isDirectory: false,
                detectedRules: []
            )
        }
        
        // Check if this directory should be ignored
        if shouldIgnore(name: name, patterns: ignorePatterns) {
            return DirectoryNode(
                id: UUID(),
                path: url.path,
                name: name,
                children: [],
                isDirectory: true,
                detectedRules: []
            )
        }
        
        // Get directory contents
        guard let contents = try? FileManager.default.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return DirectoryNode(
                id: UUID(),
                path: url.path,
                name: name,
                children: [],
                isDirectory: true,
                detectedRules: []
            )
        }
        
        // Recursively build children
        var children: [DirectoryNode] = []
        for item in contents {
            let childName = item.lastPathComponent
            
            // Skip if matches ignore pattern
            if shouldIgnore(name: childName, patterns: ignorePatterns) {
                continue
            }
            
            let child = try buildDirectoryTree(
                at: item,
                name: childName,
                ignorePatterns: ignorePatterns
            )
            children.append(child)
        }
        
        return DirectoryNode(
            id: UUID(),
            path: url.path,
            name: name,
            children: children.sorted { $0.name < $1.name },
            isDirectory: true,
            detectedRules: []
        )
    }
    
    private func shouldIgnore(name: String, patterns: [String]) -> Bool {
        // Always ignore .git
        if name == ".git" {
            return true
        }
        
        for pattern in patterns {
            // Simple pattern matching - handle basic cases
            let cleanPattern = pattern.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            
            if pattern.hasSuffix("/") {
                // Directory pattern
                if name == cleanPattern {
                    return true
                }
            } else {
                // File or directory pattern
                if name == cleanPattern || name.hasPrefix(cleanPattern) {
                    return true
                }
            }
        }
        
        return false
    }
}

