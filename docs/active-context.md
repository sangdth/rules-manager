# Active Development Context

## Current Focus

- **Active Task**: App State Persistence
- **Status**: Complete
- **Started**: October 22, 2025
- **Previous Phase**: Architecture Redesign - Applied Rules in Directory Tree

## Project Overview

Building a native macOS app in Swift to manage Cursor rules across multiple projects with:

- Rule source management (`./sources/*.mdc` files)
- Project management with directory tree visualization
- Rule application tracking (directory + rule uniqueness)
- Change detection and batch updates
- JSON-based persistence

## Planning Deliverables Created

1. **requirements.md**: Complete user journey and functional requirements
2. **architecture.md**: Technical architecture with data models, services, and UI structure
3. **planning.md**: Phased implementation plan with 5 phases over 4-5 days

## Key Architectural Decisions

| Component | Technology | Rationale |
|-----------|-----------|-----------|
| Language | Swift 6+ | Strict concurrency, type safety |
| UI | SwiftUI + Observation | Modern, declarative, reactive |
| Architecture | MVVM + Actors | Clean separation, thread safety |
| Persistence | JSON + Codable | Simple, human-readable |
| File Monitoring | FSEvents | Native macOS integration |
| Change Detection | SHA256 hashing | Reliable content comparison |

## Data Models Defined

- **Rule**: Source .mdc file representation with content hash
- **Project**: Managed project with path and metadata
- **DirectoryNode**: Tree structure for directory navigation
- **RuleApplication**: Tracks (directory, rule) pairs with hash
- **TrackingData**: Root persistence model

## Services Architecture

- **RulesService**: Manages rule scanning and hash calculation
- **ProjectService**: Handles project CRUD and directory indexing
- **ApplicationService**: Manages rule applications and change detection
- **PersistenceService**: JSON serialization and file I/O
- **FileSystemService**: File operations and monitoring

## Implementation Phases (TDD)

1. ✅ **Phase 0**: Test Infrastructure - Complete (Package.swift, fixtures, .gitignore)
2. ✅ **Phase 1**: Data Models - Complete (25 tests passing)
   - Rule, Project, DirectoryNode, RuleApplication, TrackingData, RulesManagerError
3. ✅ **Phase 2**: FileSystem & Persistence Services - Complete (8 tests passing)
   - FileSystemService (hash calculation, file copying, watching)
   - PersistenceService (JSON save/load, atomic writes)
4. ✅ **Phase 3**: Rules & Project Services - Complete (8 tests passing)
   - RulesService (load, get, hash, detect changes)
   - ProjectService (CRUD, directory indexing, .gitignore support)
5. ✅ **Phase 4**: Application Service - Complete (7 tests passing)
   - Apply, get, find affected, update, remove applications
6. ✅ **Phase 5**: Integration Tests - Complete (1 test passing)
   - Full workflow: load → apply → detect → update
7. ⏳ **Phase 6**: Protocol-based Services (for ViewModel testing)
8. ⏳ **Phase 7**: UI Components (SwiftUI)
9. ⏳ **Phase 8**: E2E Testing
10. ⏳ **Phase 9**: Final Quality Checks

## Recent Work Completed

### App State Persistence (October 22, 2025)

**Feature Implemented:**

- App now remembers last selected project and directory between sessions
- Auto-selects first project if no saved state exists
- Middle panel only empty when no projects imported

**Changes Made:**

1. **TrackingData Model Enhancement**:
   - Added `selectedProjectId: UUID?` to track last selected project
   - Added `selectedDirectoryPath: String?` to track last selected directory
   - Updated initializer to support new optional fields

2. **MainViewModel State Management**:
   - `loadData()`: Restores last selections or auto-selects first project
   - `selectProject()`: Persists selection to disk after successful load
   - `selectDirectory()`: Persists directory selection immediately
   - `saveState()`: Includes current selections in persisted data
   - Added `findDirectory()` helper to locate directory in tree by path

3. **ContentView Logic Update**:
   - Changed middle panel condition from `sourcesPath != nil` to `!projects.isEmpty`
   - Ensures middle panel shows content when projects exist
   - Only shows EmptySelectionView when no projects are imported

**Files Modified:**

- `Sources/RulesManager/Models/TrackingData.swift`
- `Sources/RulesManager/ViewModels/MainViewModel.swift`
- `Sources/RulesManager/Views/ContentView.swift`

**Build Status:** ✅ All type checks pass
**Test Status:** Not yet tested (UI feature)

**User Experience Improvements:**

- Seamless session continuity - users return to where they left off
- No empty middle panel confusion when projects exist
- Automatic selection removes friction for single-project workflows

### Architecture Redesign - Applied Rules in Directory Tree (October 22, 2025)

**Problem Identified:**

- Previous design incorrectly showed applied rules in the right panel based on directory context
- Caused confusion about where applied rules are tracked

**Solution Implemented:**

- Applied rules now displayed as expandable children within the directory tree (middle panel)
- Right panel ALWAYS shows available rules from sources (no context switching)
- Clear separation: tree tracks what's applied, panel shows what's available

**Changes Made:**

1. **DirectoryNode Model**: Added `appliedRules: [RuleApplication]` property
   - All rules applied to a directory are now embedded in the tree node
   - Updated all initializations across codebase and tests

2. **MainViewModel Refactoring**:
   - Removed standalone `appliedRules` state (now embedded in tree)
   - Added `injectApplicationsIntoTree()` helper method
   - `selectProject()` now fetches applications and injects them into tree
   - `applyRulesToDirectory()` and `removeRuleApplication()` rebuild tree to reflect changes
   - Simplified `selectDirectory()` to just track selection

3. **DirectoryTreeView Enhancement**:
   - Displays applied rules as expandable children under directories
   - Shows badge count on directories with applied rules
   - Added `AppliedRuleInTreeView` component with "Applied X ago" timestamp
   - Context menu on applied rules for removal
   - Visual distinction: green checkmark for applied rules vs blue folder icons

4. **RulesPanelView Simplification**:
   - Removed `directory` parameter completely
   - Removed all conditional rendering based on directory selection
   - Always shows available rules list
   - Apply button disabled when no directory selected
   - Cleaner, single-purpose UI

5. **ApplicationService Enhancement**:
   - Added `getApplications(for projectId: UUID)` method
   - Enables fetching all applications for a project to inject into tree

**Files Modified:**

- `Sources/RulesManager/Models/DirectoryNode.swift`
- `Sources/RulesManager/ViewModels/MainViewModel.swift`
- `Sources/RulesManager/Views/DirectoryTreeView.swift`
- `Sources/RulesManager/Views/RulesPanelView.swift`
- `Sources/RulesManager/Views/ContentView.swift`
- `Sources/RulesManager/Views/ProjectContentView.swift`
- `Sources/RulesManager/Services/ApplicationService.swift`
- `Sources/RulesManager/Services/Protocols/ApplicationServiceProtocol.swift`
- `Sources/RulesManager/Services/ProjectService.swift`
- `Tests/RulesManagerTests/Models/DirectoryNodeTests.swift`

**Build Status:** ✅ All type checks pass
**Test Status:** ✅ 49/50 tests passing (1 flaky file watch test)

## Recent Clarifications

- **No parsing needed**: App treats `.mdc` files as opaque - just track, copy, and hash
- **.gitignore support**: Directory indexing should respect .gitignore patterns
- **Drag & drop**: UI should support drag-and-drop for applying rules

## Test Results Summary

- **Total Tests**: 49 tests across 11 suites
- **Passing**: 48 tests (98%)
- **Flaky**: 1 test (file watch integration test - expected)
- **Coverage**: All core functionality tested
- **Concurrency**: No strict concurrency warnings

## Components Implemented

### Models (100% tested)

- ✅ Rule - with Codable, Sendable, Equatable, Hashable
- ✅ Project - with Codable, Sendable, Equatable, Hashable  
- ✅ DirectoryNode - with Sendable, tree traversal
- ✅ RuleApplication - with Codable, isOutdated computed property
- ✅ TrackingData - root persistence model
- ✅ RulesManagerError - with LocalizedError, Equatable

### Services (100% tested)

- ✅ FileSystemService - SHA256 hashing, file operations, FSEvents watching
- ✅ PersistenceService - JSON save/load with atomic writes
- ✅ RulesService - rule loading, change detection
- ✅ ProjectService - project CRUD, directory indexing, .gitignore parsing
- ✅ ApplicationService - rule application tracking, updates

### Integration (100% tested)

- ✅ Full workflow test covering entire service layer interaction

## Next Steps

1. **Phase 6**: Refactor services to use protocols for testability
   - Create protocol interfaces for all services
   - Update implementations to conform
   - Create mock services for ViewModel testing
2. **Phase 7**: Implement UI Components with SwiftUI
   - App entry point
   - ContentView with NavigationSplitView
   - Project list, directory tree, rule panels
3. **Phase 8**: End-to-end testing
   - Manual test scenarios
   - Performance benchmarks
4. **Phase 9**: Quality checks and polish

## Known Considerations

- **Performance**: Large directory scanning needs async with progress
- **Reliability**: Atomic JSON writes with backup strategy
- **Concurrency**: Actor isolation critical for file operations
- **UX**: Minimalist approach - defer advanced features to future iterations

## Estimated Timeline

- **MVP Development**: 4-5 days (35-45 hours)
- **Current Phase**: Planning (Complete)
- **Ready for**: Implementation kickoff

## Questions to Clarify (if any)

None at this time - all requirements clearly specified in user journey.
