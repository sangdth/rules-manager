<!-- 356f69c4-c2f0-43b1-b85b-858676ce52d9 0fcbf317-1b4b-4edb-962a-f5fd847fdbb0 -->
# Display Applied Rules in Selected Project

## Models

### 1. Create `IDEConfiguration` Model

```swift
// Sources/RulesManager/Models/IDEConfiguration.swift
struct IDEConfiguration: Codable, Hashable, Sendable {
    let name: String           // e.g., "Cursor", "VSCode"
    let rulesFolder: String    // e.g., ".cursor/rules"
    let fileExtension: String  // e.g., ".mdc"
    
    static let cursor = IDEConfiguration(
        name: "Cursor",
        rulesFolder: ".cursor/rules",
        fileExtension: ".mdc"
    )
}
```

### 2. Update `Project` Model

Add IDE configuration field:

```swift
// Sources/RulesManager/Models/Project.swift
let ideConfig: IDEConfiguration  // Add this field
```

Update initializers and tests to include default `IDEConfiguration.cursor`.

### 3. Create `AppliedRuleStatus` Enum

```swift
// Sources/RulesManager/Models/AppliedRuleStatus.swift
enum AppliedRuleStatus {
    case appliedByUs(RuleApplication)    // We tracked this application
    case manuallyAdded(fileName: String) // File exists but not in our tracking
    case missing(RuleApplication)        // Tracked but file doesn't exist
}
```

### 4. Create `DetectedAppliedRule` Model

```swift
// Sources/RulesManager/Models/DetectedAppliedRule.swift
struct DetectedAppliedRule: Identifiable, Hashable {
    let id: UUID
    let fileName: String
    let directoryPath: String
    let status: AppliedRuleStatus
    let fileHash: String?  // Hash of actual file content
}
```

## Services

### 5. Add Filesystem Scanning to `FileSystemService`

```swift
// Sources/RulesManager/Services/FileSystemService.swift
actor FileSystemService {
    // New method
    func scanAppliedRules(
        in projectPath: String,
        ideConfig: IDEConfiguration
    ) async throws -> [String: [String]] {
        // Returns [directoryPath: [fileName]]
        // Recursively scan project for ideConfig.rulesFolder directories
        // List all files with ideConfig.fileExtension
        // Return dictionary mapping directory paths to found rule files
    }
}
```

### 6. Add Detection Logic to `ApplicationService`

```swift
// Sources/RulesManager/Services/ApplicationService.swift
actor ApplicationService {
    // New method
    func detectAppliedRules(
        projectId: UUID,
        scannedFiles: [String: [String]]
    ) async -> [String: [DetectedAppliedRule]] {
        // Merge scanned files with tracked applications
        // Return dictionary mapping directory paths to detected rules
        // Status logic:
        //   - Both exist: .appliedByUs
        //   - Only file: .manuallyAdded
        //   - Only tracking: .missing
    }
}
```

## ViewModel

### 7. Update `MainViewModel`

```swift
// Sources/RulesManager/ViewModels/MainViewModel.swift

// Add state
var detectedAppliedRules: [String: [DetectedAppliedRule]] = [:]

// Modify selectProject() to scan for applied rules
func selectProject(_ project: Project) async {
    // ... existing code ...
    
    // Scan filesystem for applied rules
    let scannedFiles = try await fileSystemService.scanAppliedRules(
        in: project.path,
        ideConfig: project.ideConfig
    )
    
    // Detect and merge with tracking
    detectedAppliedRules = await applicationService.detectAppliedRules(
        projectId: project.id,
        scannedFiles: scannedFiles
    )
    
    // Inject into tree (modified to use DetectedAppliedRule)
    directoryTree = injectDetectedRulesIntoTree(baseTree, detected: detectedAppliedRules)
}

// Update tree injection method
private func injectDetectedRulesIntoTree(
    _ node: DirectoryNode,
    detected: [String: [DetectedAppliedRule]]
) -> DirectoryNode {
    // Similar to current injectApplicationsIntoTree
    // But uses DetectedAppliedRule instead
}
```

### 8. Update `DirectoryNode`

Replace `appliedRules: [RuleApplication]` with `detectedRules: [DetectedAppliedRule]`:

```swift
// Sources/RulesManager/Models/DirectoryNode.swift
let detectedRules: [DetectedAppliedRule]  // Changed from appliedRules
```

## UI Components

### 9. Update `DirectoryTreeView`

Modify to display `DetectedAppliedRule` with status indicators:

```swift
// Sources/RulesManager/Views/DirectoryTreeView.swift

// Update AppliedRuleInTreeView -> DetectedRuleInTreeView
struct DetectedRuleInTreeView: View {
    let rule: DetectedAppliedRule
    
    var body: some View {
        HStack {
            // Status icon
            statusIcon
            
            VStack(alignment: .leading) {
                Text(rule.fileName)
                Text(statusDescription)  // "Applied by us", "Manually added", "Missing"
            }
        }
    }
    
    var statusIcon: some View {
        switch rule.status {
        case .appliedByUs: Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
        case .manuallyAdded: Image(systemName: "questionmark.circle.fill").foregroundStyle(.orange)
        case .missing: Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.red)
        }
    }
}
```

### 10. Add Project Badge for Total Count

```swift
// Sources/RulesManager/Views/SidebarView.swift (or wherever projects are listed)

// Show badge with total detected rules count for each project
Text("\(totalDetectedRulesCount)")
    .badge()
```

### 11. Create IDE Configuration UI

```swift
// Sources/RulesManager/Views/ProjectSettingsSheet.swift (new)

// Allow user to edit project IDE configuration
// Dropdown for IDE name (Cursor, VSCode, future options)
// Text fields for rules folder and file extension
```

## Data Migration

### 12. Update `TrackingData` for Migration

```swift
// Sources/RulesManager/Models/TrackingData.swift
var version: String = "2.0"  // Bump version

// Add migration logic in PersistenceService
// When loading v1.0 data, add default IDEConfiguration.cursor to all projects
```

## Testing

### 13. Add Tests

- `IDEConfigurationTests.swift` - Test model encoding/decoding
- Update `ProjectTests.swift` - Include IDE config in tests
- Update `FileSystemServiceTests.swift` - Test `scanAppliedRules()`
- Update `ApplicationServiceTests.swift` - Test `detectAppliedRules()`
- Update integration tests to verify full scanning workflow

## Implementation Order

1. Create new models (`IDEConfiguration`, `AppliedRuleStatus`, `DetectedAppliedRule`)
2. Update `Project` model with IDE config field
3. Add filesystem scanning to `FileSystemService`
4. Add detection logic to `ApplicationService`
5. Update `DirectoryNode` to use `detectedRules`
6. Update `MainViewModel` to scan and merge data
7. Update UI components to display detected rules with status
8. Add project settings UI for IDE configuration
9. Update tests throughout
10. Run type checking and verify all tests pass

### To-dos

- [ ] Create IDEConfiguration, AppliedRuleStatus, DetectedAppliedRule models and update Project model
- [ ] Add scanAppliedRules() method to FileSystemService to recursively scan for IDE rules folders
- [ ] Add detectAppliedRules() to ApplicationService to merge scanned files with tracked applications
- [ ] Update DirectoryNode to use detectedRules instead of appliedRules
- [ ] Update MainViewModel to scan filesystem and inject detected rules into tree on project selection
- [ ] Update DirectoryTreeView to display DetectedAppliedRule with status indicators and badges
- [ ] Create project settings sheet for editing IDE configuration
- [ ] Add tests for new models and services, update existing tests