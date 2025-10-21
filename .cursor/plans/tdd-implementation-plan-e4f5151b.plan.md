<!-- e4f5151b-bbb0-49f5-a71a-3a62f1016e3d cb4f5e16-ca33-4e94-af1e-5179a29caf3b -->
# TDD Implementation Plan - Rules Manager macOS App

## Overview

This plan follows strict Test-Driven Development practices: write tests first (Red), implement code to pass tests (Green), then refactor. Each phase specifies exact test cases before implementation.

## Phase 0: Test Infrastructure Setup

### Setup Tasks

1. Create Xcode project: `RulesManager.xcodeproj`
2. Configure `Package.swift`:

   - Swift 6 language mode
   - Platform: macOS 15.0+
   - Strict concurrency: `-strict-concurrency=complete`

3. Create directory structure:
   ```
   Sources/RulesManager/
     Models/
     Services/
     ViewModels/
     Views/
     Utilities/
   Tests/RulesManagerTests/
     Models/
     Services/
     ViewModels/
     Integration/
     Fixtures/
   ```

4. Configure SwiftLint with rules for Swift 6
5. Create `.gitignore` (exclude build artifacts, .DS_Store, xcuserdata)
6. Set up test fixtures directory at `Tests/RulesManagerTests/Fixtures/`

### Test Fixtures to Create

Create in `Tests/RulesManagerTests/Fixtures/`:

- `test-sources/` directory with sample .mdc files:
  - `rule1.mdc` (content: "# Rule 1\nTest content")
  - `rule2.mdc` (content: "# Rule 2\nAnother rule")
- `test-project/` directory with sample structure:
  - `src/components/`
  - `src/utils/`
  - `.gitignore` (contains: `node_modules/\n.git/`)
  - `node_modules/` (should be ignored)

## Phase 1: Data Models (TDD)

### 1.1 Rule Model Tests

**File**: `Tests/RulesManagerTests/Models/RuleTests.swift`

**Write these tests FIRST**:

```swift
import Testing
@testable import RulesManager

@Suite("Rule Model Tests")
struct RuleTests {
    @Test("Rule conforms to Codable")
    func testRuleCodable() async throws {
        let rule = Rule(
            id: UUID(),
            name: "test-rule",
            path: "/path/to/test-rule.mdc",
            contentHash: "abc123",
            lastModified: Date()
        )
        let encoded = try JSONEncoder().encode(rule)
        let decoded = try JSONDecoder().decode(Rule.self, from: encoded)
        #expect(decoded.id == rule.id)
        #expect(decoded.name == rule.name)
    }
    
    @Test("Rule conforms to Sendable")
    func testRuleSendable() {
        // Compile-time check: if this compiles, Sendable works
        let rule = Rule(id: UUID(), name: "test", path: "/test", contentHash: "hash", lastModified: Date())
        Task {
            let _ = rule  // Should compile without warnings
        }
    }
    
    @Test("Rule equality based on id")
    func testRuleEquality() {
        let id = UUID()
        let rule1 = Rule(id: id, name: "rule1", path: "/path1", contentHash: "hash1", lastModified: Date())
        let rule2 = Rule(id: id, name: "rule2", path: "/path2", contentHash: "hash2", lastModified: Date())
        #expect(rule1 == rule2)  // Same id means equal
    }
}
```

**Then implement**: `Sources/RulesManager/Models/Rule.swift`

### 1.2 Project Model Tests

**File**: `Tests/RulesManagerTests/Models/ProjectTests.swift`

**Tests to write**:

- Codable conformance
- Sendable conformance  
- Equality based on id
- Path validation (non-empty path)

**Then implement**: `Sources/RulesManager/Models/Project.swift`

### 1.3 DirectoryNode Model Tests

**File**: `Tests/RulesManagerTests/Models/DirectoryNodeTests.swift`

**Tests to write**:

- Sendable conformance (no Codable needed)
- Recursive children structure
- Equality based on id
- Tree traversal helper (find node by path)

**Then implement**: `Sources/RulesManager/Models/DirectoryNode.swift`

### 1.4 RuleApplication Model Tests

**File**: `Tests/RulesManagerTests/Models/RuleApplicationTests.swift`

**Tests to write**:

- Codable conformance
- Sendable conformance
- Unique constraint: (projectId, directoryPath, ruleName) tuple uniqueness
- isOutdated computed property (requires current hash comparison)

**Then implement**: `Sources/RulesManager/Models/RuleApplication.swift`

### 1.5 TrackingData Model Tests

**File**: `Tests/RulesManagerTests/Models/TrackingDataTests.swift`

**Tests to write**:

- Codable round-trip with all nested types
- Version string defaults to "1.0"
- Empty initialization

**Then implement**: `Sources/RulesManager/Models/TrackingData.swift`

### 1.6 Error Types Tests

**File**: `Tests/RulesManagerTests/Models/RulesManagerErrorTests.swift`

**Tests to write**:

- LocalizedError conformance
- All error cases defined
- Error descriptions are user-friendly

**Then implement**: `Sources/RulesManager/Models/RulesManagerError.swift`

**Acceptance Criteria for Phase 1**:

- All model tests pass (green)
- No strict concurrency warnings
- SwiftLint passes
- Models compile and are usable

## Phase 2: Service Layer - Part 1 (FileSystemService & PersistenceService)

### 2.1 FileSystemService Tests

**File**: `Tests/RulesManagerTests/Services/FileSystemServiceTests.swift`

**Write tests FIRST**:

```swift
import Testing
import Foundation
@testable import RulesManager

@Suite("FileSystemService Tests")
struct FileSystemServiceTests {
    
    @Test("Calculate SHA256 hash for file")
    func testCalculateFileHash() async throws {
        let service = FileSystemService()
        let testFile = Bundle.module.url(forResource: "rule1", withExtension: "mdc", subdirectory: "Fixtures/test-sources")!
        let hash = try await service.calculateFileHash(at: testFile.path)
        #expect(hash.count == 64)  // SHA256 produces 64 hex chars
        
        // Hash should be consistent
        let hash2 = try await service.calculateFileHash(at: testFile.path)
        #expect(hash == hash2)
    }
    
    @Test("Copy rule file to destination")
    func testCopyRuleToDirectory() async throws {
        let service = FileSystemService()
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        
        let sourceFile = Bundle.module.url(forResource: "rule1", withExtension: "mdc", subdirectory: "Fixtures/test-sources")!
        let rule = Rule(id: UUID(), name: "rule1", path: sourceFile.path, contentHash: "hash", lastModified: Date())
        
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
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        
        let sourceFile = Bundle.module.url(forResource: "rule1", withExtension: "mdc", subdirectory: "Fixtures/test-sources")!
        let rule = Rule(id: UUID(), name: "rule1", path: sourceFile.path, contentHash: "hash", lastModified: Date())
        
        let destPath = tempDir.appendingPathComponent(".cursor/rules").path
        try await service.copyRuleToDirectory(rule: rule, destination: destPath)
        
        let expectedFile = tempDir.appendingPathComponent(".cursor/rules/rule1.mdc")
        #expect(FileManager.default.fileExists(atPath: expectedFile.path))
    }
    
    @Test("Watch directory triggers callback on changes")
    func testWatchDirectory() async throws {
        // Note: File watching tests are integration tests, may be flaky
        let service = FileSystemService()
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { 
            try? FileManager.default.removeItem(at: tempDir)
            Task { await service.stopWatching() }
        }
        
        var changeDetected = false
        try await service.watchDirectory(at: tempDir.path) {
            changeDetected = true
        }
        
        // Create a file in the watched directory
        let testFile = tempDir.appendingPathComponent("test.mdc")
        try "test content".write(to: testFile, atomically: true, encoding: .utf8)
        
        // Wait briefly for FSEvents to fire
        try await Task.sleep(for: .milliseconds(500))
        
        #expect(changeDetected)
    }
}
```

**Then implement**: `Sources/RulesManager/Services/FileSystemService.swift`

Implementation notes:

- Use `CryptoKit` for SHA256 hashing
- Use `FileManager` for file operations
- Wrap FSEvents API in async/await pattern
- Handle errors and throw `RulesManagerError.fileSystemError`

### 2.2 PersistenceService Tests

**File**: `Tests/RulesManagerTests/Services/PersistenceServiceTests.swift`

**Write tests FIRST**:

```swift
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
            rules: [Rule(id: UUID(), name: "rule1", path: "/path", contentHash: "hash", lastModified: Date())],
            projects: [Project(id: UUID(), name: "Project1", path: "/project", addedDate: Date())],
            applications: []
        )
        
        try await service.save(trackingData)
        
        #expect(FileManager.default.fileExists(atPath: tempFile.path))
        
        let loaded = try await service.load()
        #expect(loaded.rules.count == 1)
        #expect(loaded.rules[0].name == "rule1")
        #expect(loaded.projects.count == 1)
        #expect(loaded.version == "1.0")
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
        let inode1 = try FileManager.default.attributesOfItem(atPath: tempFile.path)[.systemFileNumber] as? UInt64
        
        // Second write (should replace atomically)
        try await service.save(trackingData)
        let inode2 = try FileManager.default.attributesOfItem(atPath: tempFile.path)[.systemFileNumber] as? UInt64
        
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
```

**Then implement**: `Sources/RulesManager/Services/PersistenceService.swift`

Implementation notes:

- Default file location: `~/Library/Application Support/RulesManager/tracking-data.json`
- Use `JSONEncoder` with `.prettyPrinted` for human readability
- Atomic write: write to temp file, then `FileManager.moveItem`
- Return empty `TrackingData` if file doesn't exist

**Acceptance Criteria for Phase 2.1 & 2.2**:

- All FileSystemService tests pass
- All PersistenceService tests pass
- No data race warnings
- Manual test: create/copy files successfully

## Phase 3: Service Layer - Part 2 (RulesService & ProjectService)

### 3.1 RulesService Tests

**File**: `Tests/RulesManagerTests/Services/RulesServiceTests.swift`

**Write tests FIRST**:

```swift
import Testing
@testable import RulesManager

@Suite("RulesService Tests")
struct RulesServiceTests {
    
    @Test("Load rules from sources directory")
    func testLoadRules() async throws {
        let sourcesPath = Bundle.module.url(forResource: "test-sources", withExtension: nil, subdirectory: "Fixtures")!.path
        let service = RulesService(sourcesPath: sourcesPath, fileSystemService: FileSystemService())
        
        let rules = try await service.loadRules()
        
        #expect(rules.count == 2)
        #expect(rules.contains { $0.name == "rule1" })
        #expect(rules.contains { $0.name == "rule2" })
        
        // Verify hashes are calculated
        #expect(rules.allSatisfy { $0.contentHash.count == 64 })
    }
    
    @Test("Get rule by name")
    func testGetRuleByName() async throws {
        let sourcesPath = Bundle.module.url(forResource: "test-sources", withExtension: nil, subdirectory: "Fixtures")!.path
        let service = RulesService(sourcesPath: sourcesPath, fileSystemService: FileSystemService())
        try await service.loadRules()
        
        let rule = await service.getRule(named: "rule1")
        #expect(rule != nil)
        #expect(rule?.name == "rule1")
        
        let missing = await service.getRule(named: "nonexistent")
        #expect(missing == nil)
    }
    
    @Test("Calculate hash for rule")
    func testCalculateHash() async throws {
        let sourcesPath = Bundle.module.url(forResource: "test-sources", withExtension: nil, subdirectory: "Fixtures")!.path
        let service = RulesService(sourcesPath: sourcesPath, fileSystemService: FileSystemService())
        let rules = try await service.loadRules()
        let rule = rules.first!
        
        let hash = try await service.calculateHash(for: rule)
        #expect(hash.count == 64)
        #expect(hash == rule.contentHash)
    }
    
    @Test("Detect changes in rules")
    func testDetectChanges() async throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        
        // Create initial rule file
        let ruleFile = tempDir.appendingPathComponent("test-rule.mdc")
        try "Initial content".write(to: ruleFile, atomically: true, encoding: .utf8)
        
        let service = RulesService(sourcesPath: tempDir.path, fileSystemService: FileSystemService())
        let initialRules = try await service.loadRules()
        let initialHash = initialRules[0].contentHash
        
        // Modify the rule file
        try "Modified content".write(to: ruleFile, atomically: true, encoding: .utf8)
        
        let changes = try await service.detectChanges()
        
        #expect(changes.count == 1)
        #expect(changes[0].name == "test-rule")
        #expect(changes[0].contentHash != initialHash)
    }
}
```

**Then implement**: `Sources/RulesManager/Services/RulesService.swift`

Implementation notes:

- Scan directory using `FileManager.contentsOfDirectory`
- Filter for `.mdc` extension only
- Store rules in dictionary by name for fast lookup
- `detectChanges` compares current hashes with stored hashes

### 3.2 ProjectService Tests

**File**: `Tests/RulesManagerTests/Services/ProjectServiceTests.swift`

**Write tests FIRST**:

```swift
import Testing
@testable import RulesManager

@Suite("ProjectService Tests")
struct ProjectServiceTests {
    
    @Test("Add project")
    func testAddProject() async throws {
        let service = ProjectService()
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        
        let project = try await service.addProject(name: "TestProject", path: tempDir.path)
        
        #expect(project.name == "TestProject")
        #expect(project.path == tempDir.path)
        
        let projects = await service.getAllProjects()
        #expect(projects.count == 1)
        #expect(projects[0].id == project.id)
    }
    
    @Test("Reject invalid project path")
    func testRejectInvalidPath() async {
        let service = ProjectService()
        
        await #expect(throws: RulesManagerError.invalidPath) {
            try await service.addProject(name: "Invalid", path: "/nonexistent/path/xyz")
        }
    }
    
    @Test("Remove project")
    func testRemoveProject() async throws {
        let service = ProjectService()
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        
        let project = try await service.addProject(name: "TestProject", path: tempDir.path)
        try await service.removeProject(id: project.id)
        
        let projects = await service.getAllProjects()
        #expect(projects.isEmpty)
    }
    
    @Test("Index directory structure")
    func testIndexDirectory() async throws {
        let testProjectPath = Bundle.module.url(forResource: "test-project", withExtension: nil, subdirectory: "Fixtures")!.path
        let service = ProjectService()
        
        let tree = try await service.indexDirectory(at: testProjectPath)
        
        #expect(tree.name == "test-project")
        #expect(tree.isDirectory)
        #expect(tree.children.count > 0)
        
        // Verify src directory exists
        let srcNode = tree.children.first { $0.name == "src" }
        #expect(srcNode != nil)
        #expect(srcNode?.children.count == 2)  // components and utils
    }
    
    @Test("Respect gitignore when indexing")
    func testRespectGitignore() async throws {
        let testProjectPath = Bundle.module.url(forResource: "test-project", withExtension: nil, subdirectory: "Fixtures")!.path
        let service = ProjectService()
        
        let tree = try await service.indexDirectory(at: testProjectPath)
        
        // node_modules should be excluded
        let hasNodeModules = tree.children.contains { $0.name == "node_modules" }
        #expect(!hasNodeModules)
        
        // .git should be excluded
        let hasGit = tree.children.contains { $0.name == ".git" }
        #expect(!hasGit)
    }
}
```

**Then implement**: `Sources/RulesManager/Services/ProjectService.swift`

Implementation notes:

- Validate path exists using `FileManager.fileExists`
- Store projects in array, generate UUID for each
- `indexDirectory` recursively builds `DirectoryNode` tree
- Parse `.gitignore` and exclude matching patterns
- Use `.gitignore` parsing library or implement simple pattern matching

**Acceptance Criteria for Phase 3**:

- All RulesService tests pass
- All ProjectService tests pass
- .gitignore patterns correctly exclude directories
- No concurrency warnings

## Phase 4: Service Layer - Part 3 (ApplicationService)

### 4.1 ApplicationService Tests

**File**: `Tests/RulesManagerTests/Services/ApplicationServiceTests.swift`

**Write tests FIRST**:

```swift
import Testing
@testable import RulesManager

@Suite("ApplicationService Tests")
struct ApplicationServiceTests {
    
    @Test("Apply rule to directory")
    func testApplyRule() async throws {
        let service = ApplicationService()
        let projectId = UUID()
        
        let app = try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/src",
            ruleName: "rule1",
            contentHash: "abc123"
        )
        
        #expect(app.projectId == projectId)
        #expect(app.directoryPath == "/test/project/src")
        #expect(app.ruleName == "rule1")
        #expect(app.appliedHash == "abc123")
    }
    
    @Test("Get applications for directory")
    func testGetApplicationsForDirectory() async throws {
        let service = ApplicationService()
        let projectId = UUID()
        
        try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/src",
            ruleName: "rule1",
            contentHash: "hash1"
        )
        try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/src",
            ruleName: "rule2",
            contentHash: "hash2"
        )
        
        let apps = await service.getApplications(for: "/test/project/src")
        
        #expect(apps.count == 2)
        #expect(apps.map { $0.ruleName }.sorted() == ["rule1", "rule2"])
    }
    
    @Test("Prevent duplicate application")
    func testPreventDuplicate() async throws {
        let service = ApplicationService()
        let projectId = UUID()
        
        try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/src",
            ruleName: "rule1",
            contentHash: "hash1"
        )
        
        // Applying same rule to same directory should be idempotent or throw
        await #expect(throws: RulesManagerError.self) {
            try await service.applyRule(
                projectId: projectId,
                directoryPath: "/test/project/src",
                ruleName: "rule1",
                contentHash: "hash1"
            )
        }
    }
    
    @Test("Find affected applications")
    func testFindAffectedApplications() async throws {
        let service = ApplicationService()
        let projectId = UUID()
        
        try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/src",
            ruleName: "rule1",
            contentHash: "oldhash"
        )
        try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/lib",
            ruleName: "rule1",
            contentHash: "oldhash"
        )
        try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/lib",
            ruleName: "rule2",
            contentHash: "hash2"
        )
        
        let affected = await service.findAffectedApplications(ruleName: "rule1")
        
        #expect(affected.count == 2)
        #expect(affected.allSatisfy { $0.ruleName == "rule1" })
    }
    
    @Test("Update applications")
    func testUpdateApplications() async throws {
        let service = ApplicationService()
        let projectId = UUID()
        
        let app = try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/src",
            ruleName: "rule1",
            contentHash: "oldhash"
        )
        
        try await service.updateApplications([app], newHash: "newhash")
        
        let updated = await service.getApplications(for: "/test/project/src")
        #expect(updated[0].appliedHash == "newhash")
    }
    
    @Test("Remove application")
    func testRemoveApplication() async throws {
        let service = ApplicationService()
        let projectId = UUID()
        
        let app = try await service.applyRule(
            projectId: projectId,
            directoryPath: "/test/project/src",
            ruleName: "rule1",
            contentHash: "hash1"
        )
        
        try await service.removeApplication(id: app.id)
        
        let apps = await service.getApplications(for: "/test/project/src")
        #expect(apps.isEmpty)
    }
}
```

**Then implement**: `Sources/RulesManager/Services/ApplicationService.swift`

Implementation notes:

- Store applications in array
- Check for duplicates before adding (projectId + directoryPath + ruleName)
- `updateApplications` finds by ID and updates hash + date
- Thread-safe with actor isolation

**Acceptance Criteria for Phase 4**:

- All ApplicationService tests pass
- Duplicate prevention works correctly
- Update operations are idempotent

## Phase 5: Integration Tests - Services

**File**: `Tests/RulesManagerTests/Integration/ServicesIntegrationTests.swift`

**Write integration tests**:

```swift
import Testing
@testable import RulesManager

@Suite("Services Integration Tests")
struct ServicesIntegrationTests {
    
    @Test("Full workflow: load rules, create project, apply rule, detect changes, update")
    func testFullWorkflow() async throws {
        // Setup test environment
        let tempSources = FileManager.default.temporaryDirectory.appendingPathComponent("sources-\(UUID().uuidString)")
        let tempProject = FileManager.default.temporaryDirectory.appendingPathComponent("project-\(UUID().uuidString)")
        let tempData = FileManager.default.temporaryDirectory.appendingPathComponent("data-\(UUID().uuidString).json")
        
        try FileManager.default.createDirectory(at: tempSources, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: tempProject, withIntermediateDirectories: true)
        
        defer {
            try? FileManager.default.removeItem(at: tempSources)
            try? FileManager.default.removeItem(at: tempProject)
            try? FileManager.default.removeItem(at: tempData)
        }
        
        // Create test rule
        let ruleFile = tempSources.appendingPathComponent("test-rule.mdc")
        try "Initial rule content".write(to: ruleFile, atomically: true, encoding: .utf8)
        
        // Initialize services
        let fileSystemService = FileSystemService()
        let rulesService = RulesService(sourcesPath: tempSources.path, fileSystemService: fileSystemService)
        let projectService = ProjectService()
        let applicationService = ApplicationService()
        let persistenceService = PersistenceService(fileURL: tempData)
        
        // Load rules
        let rules = try await rulesService.loadRules()
        #expect(rules.count == 1)
        let rule = rules[0]
        
        // Create project
        let project = try await projectService.addProject(name: "TestProject", path: tempProject.path)
        
        // Apply rule
        let application = try await applicationService.applyRule(
            projectId: project.id,
            directoryPath: tempProject.path,
            ruleName: rule.name,
            contentHash: rule.contentHash
        )
        
        // Copy rule file to project
        let destPath = tempProject.appendingPathComponent(".cursor/rules").path
        try await fileSystemService.copyRuleToDirectory(rule: rule, destination: destPath)
        
        // Verify file copied
        let copiedFile = tempProject.appendingPathComponent(".cursor/rules/test-rule.mdc")
        #expect(FileManager.default.fileExists(atPath: copiedFile.path))
        
        // Save state
        var trackingData = TrackingData(
            rules: rules,
            projects: [project],
            applications: [application]
        )
        try await persistenceService.save(trackingData)
        
        // Modify rule
        try "Modified rule content".write(to: ruleFile, atomically: true, encoding: .utf8)
        
        // Detect changes
        let changes = try await rulesService.detectChanges()
        #expect(changes.count == 1)
        let newHash = changes[0].contentHash
        
        // Find affected
        let affected = await applicationService.findAffectedApplications(ruleName: rule.name)
        #expect(affected.count == 1)
        
        // Update applications
        try await applicationService.updateApplications(affected, newHash: newHash)
        
        // Copy updated rule
        try await fileSystemService.copyRuleToDirectory(rule: changes[0], destination: destPath)
        
        // Verify updated content
        let updatedContent = try String(contentsOf: copiedFile)
        #expect(updatedContent == "Modified rule content")
        
        // Save final state
        trackingData.rules = try await rulesService.loadRules()
        trackingData.applications = await applicationService.getApplications(for: tempProject.path)
        try await persistenceService.save(trackingData)
        
        // Load and verify
        let loaded = try await persistenceService.load()
        #expect(loaded.rules[0].contentHash == newHash)
        #expect(loaded.applications[0].appliedHash == newHash)
    }
}
```

**Acceptance Criteria for Phase 5**:

- Integration test passes end-to-end
- All services work together correctly
- No data loss during operations

## Phase 6: ViewModels (TDD)

### 6.1 MainViewModel Tests

**File**: `Tests/RulesManagerTests/ViewModels/MainViewModelTests.swift`

**Write tests with mock services**:

```swift
import Testing
@testable import RulesManager

// Mock services for testing
actor MockRulesService {
    var mockRules: [Rule] = []
    func loadRules() async throws -> [Rule] { mockRules }
    func getRule(named: String) async -> Rule? { mockRules.first { $0.name == named } }
    func calculateHash(for rule: Rule) async throws -> String { rule.contentHash }
    func detectChanges() async throws -> [Rule] { [] }
}

@Suite("MainViewModel Tests")
@MainActor
struct MainViewModelTests {
    
    @Test("Load data populates state")
    func testLoadData() async throws {
        // Create mock services
        let mockRules = [
            Rule(id: UUID(), name: "rule1", path: "/path1", contentHash: "hash1", lastModified: Date())
        ]
        let mockProjects = [
            Project(id: UUID(), name: "Project1", path: "/project1", addedDate: Date())
        ]
        
        // ... Create ViewModel with mock services ...
        // ... Call loadData() ...
        // ... Assert state is updated ...
        
        #expect(viewModel.rules.count == 1)
        #expect(viewModel.projects.count == 1)
        #expect(viewModel.isLoading == false)
    }
    
    @Test("Add project updates state")
    func testAddProject() async {
        // ... Test implementation ...
    }
    
    @Test("Remove project updates state")
    func testRemoveProject() async {
        // ... Test implementation ...
    }
    
    @Test("Select project loads directory tree")
    func testSelectProject() async {
        // ... Test implementation ...
    }
    
    @Test("Apply rules creates applications")
    func testApplyRules() async {
        // ... Test implementation ...
    }
    
    @Test("Detect changes sets hasChanges flag")
    func testDetectChanges() async {
        // ... Test implementation ...
    }
    
    @Test("Update all affected processes all outdated applications")
    func testUpdateAllAffected() async {
        // ... Test implementation ...
    }
    
    @Test("Error handling sets error message")
    func testErrorHandling() async {
        // ... Test implementation ...
    }
}
```

**Then implement**: `Sources/RulesManager/ViewModels/MainViewModel.swift`

Implementation notes:

- Make services protocol-based for testing (create protocols first)
- All mutations on `@MainActor`
- Handle loading state properly
- Catch errors and set errorMessage

### 6.2 Protocol-Based Services (Refactor)

**Before implementing ViewModels, refactor services to use protocols**:

**Files to create**:

- `Sources/RulesManager/Services/Protocols/RulesServiceProtocol.swift`
- `Sources/RulesManager/Services/Protocols/ProjectServiceProtocol.swift`
- `Sources/RulesManager/Services/Protocols/ApplicationServiceProtocol.swift`
- `Sources/RulesManager/Services/Protocols/PersistenceServiceProtocol.swift`
- `Sources/RulesManager/Services/Protocols/FileSystemServiceProtocol.swift`

Update existing services to conform to protocols. Update tests to use protocols.

**Acceptance Criteria for Phase 6**:

- All MainViewModel tests pass with mocks
- ViewModel properly handles async operations
- Error states are properly managed
- No strict concurrency warnings

## Phase 7: UI Components (TDD with Preview-Driven Development)

For UI, testing strategy shifts to:

1. Create SwiftUI preview with test data
2. Implement view
3. Manual verification in preview
4. Optional: UI tests for critical interactions

### 7.1 App Entry Point

**File**: `Sources/RulesManager/RulesManagerApp.swift`

```swift
import SwiftUI

@main
struct RulesManagerApp: App {
    @State private var viewModel: MainViewModel
    
    init() {
        // Initialize services
        let fileSystemService = FileSystemService()
        let sourcesPath = // ... determine sources path ...
        let rulesService = RulesService(sourcesPath: sourcesPath, fileSystemService: fileSystemService)
        let projectService = ProjectService()
        let applicationService = ApplicationService()
        let persistenceService = PersistenceService()
        
        viewModel = MainViewModel(
            rulesService: rulesService,
            projectService: projectService,
            applicationService: applicationService,
            persistenceService: persistenceService,
            fileSystemService: fileSystemService
        )
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .task {
                    await viewModel.loadData()
                }
        }
    }
}
```

### 7.2 ContentView Tests

**File**: `Tests/RulesManagerTests/Views/ContentViewTests.swift`

```swift
import Testing
import ViewInspector
@testable import RulesManager

@Suite("ContentView Tests")
@MainActor
struct ContentViewTests {
    
    @Test("ContentView displays navigation split view")
    func testLayout() throws {
        let viewModel = MainViewModel(/* mock services */)
        let view = ContentView(viewModel: viewModel)
        
        // Use ViewInspector to verify structure
        let splitView = try view.inspect().find(ViewType.NavigationSplitView.self)
        #expect(splitView != nil)
    }
}
```

**Then implement**: `Sources/RulesManager/Views/ContentView.swift`

### 7.3 Views to Implement (with Previews)

Each view should have:

1. Implementation file
2. Preview with sample data
3. Basic structure test

**Views**:

- `ContentView.swift`: Main layout
- `ProjectsListView.swift`: Sidebar project list
- `DirectoryTreeView.swift`: Recursive tree view
- `DirectoryTreeRowView.swift`: Individual tree row
- `RuleCardView.swift`: Rule display card
- `AppliedRulesView.swift`: Applied rules panel
- `AvailableRulesView.swift`: Available rules list
- `UpdateButtonView.swift`: Bottom bar update button

**Preview pattern**:

```swift
#Preview {
    ProjectsListView(
        projects: [
            Project(id: UUID(), name: "Project 1", path: "/path1", addedDate: Date()),
            Project(id: UUID(), name: "Project 2", path: "/path2", addedDate: Date())
        ],
        selectedProject: nil,
        onSelect: { _ in },
        onAdd: {},
        onRemove: { _ in }
    )
}
```

**Acceptance Criteria for Phase 7**:

- All views compile without warnings
- Previews render correctly
- Basic structure tests pass
- UI responds to mock data

## Phase 8: End-to-End Testing

### 8.1 Manual E2E Test Checklist

**File**: `docs/e2e-test-plan.md`

```markdown
# E2E Test Scenarios

## Scenario 1: First Run
1. Launch app
2. Verify empty state shows
3. Add sources directory with 2 rules
4. Verify rules appear in sidebar
5. Add test project
6. Verify project appears in list
7. Select project
8. Verify directory tree loads

## Scenario 2: Apply Rules
1. Select directory in tree
2. Click rule to apply
3. Verify rule appears in "Applied Rules"
4. Check filesystem: .cursor/rules/[rule].mdc exists
5. Quit and relaunch app
6. Verify applied rule persists

## Scenario 3: Change Detection
1. Edit rule file in sources
2. Verify "Changes detected" indicator appears
3. Click "Update" button
4. Verify affected rules update
5. Check filesystem: rule content updated

## Scenario 4: Error Handling
1. Delete sources directory
2. Verify error message appears
3. Try to add invalid project path
4. Verify error message shows
```

### 8.2 Performance Tests

**File**: `Tests/RulesManagerTests/Performance/PerformanceTests.swift`

```swift
import Testing
@testable import RulesManager

@Suite("Performance Tests")
struct PerformanceTests {
    
    @Test("Index large directory tree")
    func testIndexPerformance() async throws {
        // Create directory with 1000 subdirectories
        let tempDir = // ... create large structure ...
        
        let service = ProjectService()
        
        let start = Date()
        let tree = try await service.indexDirectory(at: tempDir.path)
        let duration = Date().timeIntervalSince(start)
        
        #expect(duration < 2.0)  // Must complete in < 2 seconds
        #expect(tree.children.count == 1000)
    }
    
    @Test("Load and save large tracking data")
    func testPersistencePerformance() async throws {
        // Create tracking data with 100 projects, 1000 applications
        let trackingData = // ... create large data ...
        
        let tempFile = // ...
        let service = PersistenceService(fileURL: tempFile)
        
        let start = Date()
        try await service.save(trackingData)
        let loaded = try await service.load()
        let duration = Date().timeIntervalSince(start)
        
        #expect(duration < 1.0)
        #expect(loaded.projects.count == 100)
    }
}
```

**Acceptance Criteria for Phase 8**:

- All E2E scenarios pass manually
- Performance tests meet requirements
- App handles 10+ projects
- Memory usage < 100MB

## Phase 9: Final Quality Checks

### 9.1 Pre-Release Checklist

- [ ] All unit tests pass
- [ ] All integration tests pass
- [ ] SwiftLint passes with zero warnings
- [ ] No strict concurrency warnings
- [ ] Manual E2E tests pass
- [ ] Performance benchmarks met
- [ ] Memory leak check with Instruments
- [ ] App icon added
- [ ] README updated with:
  - [ ] Installation instructions
  - [ ] Usage guide
  - [ ] Architecture overview
  - [ ] Development setup
- [ ] docs/active-context.md updated
- [ ] Git commit history is clean
- [ ] Version tagged (v1.0.0)

### 9.2 Known Limitations (Document)

Document in README:

- .gitignore parsing limitations (only basic patterns)
- FSEvents delay (up to 1 second)
- No undo/redo
- Single sources directory only

## TDD Best Practices Summary

**Red-Green-Refactor Cycle**:

1. Write failing test (Red)
2. Write minimal code to pass (Green)
3. Refactor for clarity (Refactor)
4. Repeat

**Key Principles**:

- Never write production code without a failing test
- Tests should be independent and isolated
- Use descriptive test names
- One assertion per test (when possible)
- Mock external dependencies
- Test behavior, not implementation
- Keep tests fast (<0.1s per test)

**Acceptance Criteria Per Phase**:

- All tests green before moving to next phase
- Code coverage >80% for service layer
- No skipped or disabled tests
- Manual verification for UI components

### To-dos

- [ ] Set up test infrastructure: Xcode project, Package.swift, directory structure, SwiftLint, test fixtures
- [ ] Implement data models with TDD: Write tests first for Rule, Project, DirectoryNode, RuleApplication, TrackingData, then implement
- [ ] Implement FileSystemService and PersistenceService with TDD: Write comprehensive tests, then implement
- [ ] Implement RulesService and ProjectService with TDD: Write tests including .gitignore support, then implement
- [ ] Implement ApplicationService with TDD: Write tests for rule application tracking, then implement
- [ ] Write and pass services integration tests: Full workflow from loading rules to updating applications
- [ ] Refactor services to protocol-based design for testability
- [ ] Implement ViewModels with TDD using mock services: Write tests first, then implement MainViewModel and ProjectDetailViewModel
- [ ] Implement UI components with preview-driven development: ContentView, ProjectsListView, DirectoryTreeView, RuleViews
- [ ] Perform end-to-end testing: Manual E2E scenarios, performance tests, verify all acceptance criteria
- [ ] Complete final quality checks: SwiftLint, concurrency warnings, memory leaks, documentation, pre-release checklist