# Architecture

## Technology Stack

- **Language**: Swift 6+ with strict concurrency
- **UI Framework**: SwiftUI with Observation framework
- **Platform**: macOS 15.0+
- **Build System**: Swift Package Manager
- **Persistence**: JSON files (Codable)
- **File Monitoring**: FileManager + FSEvents wrapper

## Application Architecture

### MVVM Pattern with Actors

```
┌─────────────────────────────────────────────────────┐
│                    SwiftUI Views                     │
│  (MainActor isolated, reactive to state changes)    │
└─────────────────┬───────────────────────────────────┘
                  │
                  ▼
┌─────────────────────────────────────────────────────┐
│              @Observable ViewModels                  │
│     (MainActor, orchestrates business logic)        │
└─────────────────┬───────────────────────────────────┘
                  │
                  ▼
┌─────────────────────────────────────────────────────┐
│                  Actor Services                      │
│  (Thread-safe, handles file operations & business)  │
└─────────────────────────────────────────────────────┘
```

## Data Models

### Core Domain Models

```swift
// Represents a rule file from ./sources
struct Rule: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let name: String        // Filename without extension
    let path: String        // Full path to .mdc file
    let contentHash: String // SHA256 hash for change detection
    let lastModified: Date
}

// Represents a managed project
struct Project: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let name: String        // User-friendly name
    let path: String        // Full path to project directory
    let addedDate: Date
}

// Represents a directory within a project
struct DirectoryNode: Identifiable, Hashable, Sendable {
    let id: UUID
    let path: String        // Full path
    let name: String        // Directory name
    let children: [DirectoryNode]
    let isDirectory: Bool
}

// Represents the application of a rule to a directory
struct RuleApplication: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let projectId: UUID
    let directoryPath: String  // Full path to directory
    let ruleName: String       // Name of applied rule
    let appliedHash: String    // Hash at time of application
    let appliedDate: Date
    
    // Computed: is this application outdated?
    var isOutdated: Bool {
        // Compare appliedHash with current rule hash
    }
}

// Root persistence model
struct TrackingData: Codable, Sendable {
    var rules: [Rule]
    var projects: [Project]
    var applications: [RuleApplication]
    var version: String = "1.0"
}
```

## Service Layer (Actors)

### RulesService

```swift
actor RulesService {
    private var rules: [Rule] = []
    private let sourcesPath: String
    
    // Scan sources directory for .mdc files (no parsing, just track)
    func loadRules() async throws -> [Rule]
    
    // Get single rule by name
    func getRule(named: String) async -> Rule?
    
    // Calculate hash for rule content (treat as opaque file)
    func calculateHash(for rule: Rule) async throws -> String
    
    // Detect which rules have changed
    func detectChanges() async throws -> [Rule]
}
```

### ProjectService

```swift
actor ProjectService {
    private var projects: [Project] = []
    
    // Add new project
    func addProject(name: String, path: String) async throws -> Project
    
    // Remove project
    func removeProject(id: UUID) async throws
    
    // Get all projects
    func getAllProjects() async -> [Project]
    
    // Index directory structure
    func indexDirectory(at path: String) async throws -> DirectoryNode
}
```

### ApplicationService

```swift
actor ApplicationService {
    private var applications: [RuleApplication] = []
    
    // Apply rule to directory
    func applyRule(
        projectId: UUID,
        directoryPath: String,
        ruleName: String,
        contentHash: String
    ) async throws -> RuleApplication
    
    // Get applications for a directory
    func getApplications(
        for directoryPath: String
    ) async -> [RuleApplication]
    
    // Find affected applications when rule changes
    func findAffectedApplications(
        ruleName: String
    ) async -> [RuleApplication]
    
    // Update outdated applications
    func updateApplications(
        _ applications: [RuleApplication],
        newHash: String
    ) async throws
    
    // Remove application
    func removeApplication(id: UUID) async throws
}
```

### PersistenceService

```swift
actor PersistenceService {
    private let fileURL: URL
    
    // Save tracking data to JSON
    func save(_ data: TrackingData) async throws
    
    // Load tracking data from JSON
    func load() async throws -> TrackingData
    
    // Get JSON file path
    func getDataPath() -> URL
}
```

### FileSystemService

```swift
actor FileSystemService {
    // Watch sources directory for changes
    func watchDirectory(
        at path: String,
        onChange: @Sendable @escaping () -> Void
    ) async throws
    
    // Stop watching
    func stopWatching() async
    
    // Copy rule file to destination (opaque copy, no parsing)
    func copyRuleToDirectory(
        rule: Rule,
        destination: String
    ) async throws
    
    // Calculate file hash (treat file as opaque binary/text)
    func calculateFileHash(at path: String) async throws -> String
}
```

## View Models

### MainViewModel

```swift
@MainActor
@Observable
class MainViewModel {
    // State
    var projects: [Project] = []
    var rules: [Rule] = []
    var selectedProject: Project?
    var directoryTree: DirectoryNode?
    var selectedDirectory: DirectoryNode?
    var affectedApplications: [RuleApplication] = []
    var hasChanges: Bool = false
    var isLoading: Bool = false
    var errorMessage: String?
    
    // Services
    private let rulesService: RulesService
    private let projectService: ProjectService
    private let applicationService: ApplicationService
    private let persistenceService: PersistenceService
    private let fileSystemService: FileSystemService
    
    // Actions
    func loadData() async
    func addProject(name: String, path: String) async
    func removeProject(_ project: Project) async
    func selectProject(_ project: Project) async
    func selectDirectory(_ directory: DirectoryNode) async
    func applyRulesToDirectory(_ rules: [Rule]) async
    func detectChanges() async
    func updateAllAffected() async
    func refreshRules() async
}
```

### ProjectDetailViewModel

```swift
@MainActor
@Observable
class ProjectDetailViewModel {
    var project: Project
    var directoryTree: DirectoryNode?
    var appliedRules: [String: [RuleApplication]] = [:] // Directory path -> applications
    var selectedNode: DirectoryNode?
    
    func loadDirectoryTree() async
    func getAppliedRules(for path: String) async -> [RuleApplication]
    func selectNode(_ node: DirectoryNode) async
}
```

## UI Structure

```
AppWindow
├── Sidebar
│   ├── Rules Section (sources)
│   └── Projects Section (list)
│
├── Main Content Area
│   ├── Directory Tree View
│   │   └── Expandable tree with selection
│   │
│   ├── Applied Rules Panel
│   │   └── Shows rules for selected directory
│   │
│   └── Available Rules Panel
│       └── Drag/click to apply rules
│
└── Bottom Bar
    ├── Status Indicator (changes detected)
    └── Update Button
```

### View Components

1. **ContentView**: Main app layout with NavigationSplitView
2. **ProjectsListView**: Sidebar showing all projects
3. **DirectoryTreeView**: Tree view of project directories
4. **RuleCardView**: Individual rule display
5. **AppliedRulesView**: Shows rules applied to selected directory
6. **AvailableRulesView**: Shows all available rules from sources
7. **UpdateButtonView**: Bottom bar with update action

## File System Structure

```
./sources/                  # User-managed rules
  ├── rule1.mdc
  ├── rule2.mdc
  └── ...

~/Library/Application Support/RulesManager/
  └── tracking-data.json    # Persistent app data

[Project Directories]
  └── .cursor/
      └── rules/            # Applied rules go here
          ├── rule1.mdc
          └── rule2.mdc
```

## Data Flow

### Adding a Project

1. User selects directory via NSOpenPanel
2. ProjectService validates and adds project
3. ProjectService indexes directory structure
4. UI updates with new project and tree
5. PersistenceService saves changes

### Applying a Rule

1. User selects directory in tree
2. User selects rule(s) to apply
3. ApplicationService creates RuleApplication record
4. FileSystemService copies .mdc file to `.cursor/rules/`
5. PersistenceService saves changes
6. UI shows applied rule

### Detecting Changes

1. FileSystemService monitors `./sources`
2. On change detected, RulesService recalculates hashes
3. ApplicationService compares hashes
4. UI shows affected applications count
5. Update button becomes enabled

### Updating Rules

1. User clicks Update button
2. ApplicationService finds all outdated applications
3. For each affected directory:
   - FileSystemService copies updated rule
   - ApplicationService updates hash and date
4. PersistenceService saves changes
5. UI refreshes to show updated state

## Concurrency Strategy

- **UI Layer**: `@MainActor` isolated
- **Services**: `actor` isolated for thread safety
- **File Operations**: Async/await with structured concurrency
- **Updates**: Task groups for parallel updates
- **Monitoring**: Background async task for file watching

## Error Handling

```swift
enum RulesManagerError: LocalizedError {
    case projectNotFound
    case ruleNotFound
    case invalidPath
    case fileSystemError(Error)
    case persistenceError(Error)
    case hashCalculationFailed
    case applicationNotFound
}
```

## Testing Strategy

1. **Unit Tests**: Service layer business logic
2. **Integration Tests**: File system operations
3. **UI Tests**: SwiftUI view interactions
4. **Mock Services**: Protocol-based mocking for ViewModels

## Performance Considerations

- Directory indexing: Use recursive async functions with cancellation
- Hash calculation: Background processing with progress updates
- Tree rendering: Lazy loading for large hierarchies
- JSON persistence: Debounced writes to avoid excessive I/O
- File watching: Coalesced events to prevent excessive callbacks
