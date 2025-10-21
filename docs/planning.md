# Implementation Plan

## Development Phases

### Phase 1: Project Foundation (Day 1)

**Goal**: Set up project structure and basic architecture

#### Tasks

- [ ] Create Xcode project with Swift Package structure
- [ ] Configure Package.swift with dependencies
- [ ] Set up project structure (Models, Services, Views, Utilities)
- [ ] Enable strict concurrency checking
- [ ] Configure SwiftLint
- [ ] Create basic data models (Rule, Project, DirectoryNode, RuleApplication, TrackingData)
- [ ] Set up git repository with proper .gitignore
- [ ] Create test targets

**Deliverable**: Compiling project with models defined

---

### Phase 2: Core Services (Day 1-2)

**Goal**: Implement business logic and file operations

#### Tasks

- [ ] Implement PersistenceService
  - [ ] JSON encoding/decoding
  - [ ] File path resolution (Application Support)
  - [ ] Save/load operations
  - [ ] Error handling

- [ ] Implement RulesService
  - [ ] Scan ./sources directory
  - [ ] Track .mdc files (no parsing needed, treat as opaque)
  - [ ] Calculate SHA256 hashes
  - [ ] Detect changes

- [ ] Implement ProjectService
  - [ ] Add/remove projects
  - [ ] Validate project paths
  - [ ] Directory indexing (recursive with .gitignore support)
  - [ ] Build DirectoryNode tree

- [ ] Implement ApplicationService
  - [ ] Create rule applications
  - [ ] Query applications by directory
  - [ ] Find affected applications
  - [ ] Update applications

- [ ] Implement FileSystemService
  - [ ] Copy rules to .cursor/rules/
  - [ ] File watching setup (FSEvents)
  - [ ] Hash calculation utilities

**Deliverable**: All services implemented with unit tests

---

### Phase 3: View Models (Day 2)

**Goal**: Create observable state management layer

#### Tasks

- [ ] Implement MainViewModel
  - [ ] Initialize all services
  - [ ] Load data on launch
  - [ ] Add/remove project actions
  - [ ] Select project/directory
  - [ ] Apply rules action
  - [ ] Detect changes action
  - [ ] Update all action
  - [ ] Error state management

- [ ] Implement ProjectDetailViewModel
  - [ ] Load directory tree
  - [ ] Track applied rules per directory
  - [ ] Selection state

- [ ] Add loading states and error handling
- [ ] Implement proper async task management

**Deliverable**: ViewModels ready for UI integration

---

### Phase 4: Basic UI (Day 2-3)

**Goal**: Create minimal working interface

#### Tasks

- [ ] Create App entry point
  - [ ] App lifecycle
  - [ ] Dependency injection setup

- [ ] Implement ContentView (main layout)
  - [ ] NavigationSplitView structure
  - [ ] Sidebar container
  - [ ] Main content area
  - [ ] Bottom toolbar

- [ ] Implement ProjectsListView
  - [ ] List of projects
  - [ ] Add project button (NSOpenPanel)
  - [ ] Remove project action
  - [ ] Selection handling

- [ ] Implement basic RuleCardView
  - [ ] Rule name display
  - [ ] Status indicator

**Deliverable**: Basic UI with project management working

---

### Phase 5: Directory Tree UI (Day 3)

**Goal**: Implement directory browsing

#### Tasks

- [ ] Implement DirectoryTreeView
  - [ ] Recursive tree rendering
  - [ ] Expand/collapse functionality
  - [ ] Selection state
  - [ ] Visual hierarchy (indentation)

- [ ] Add folder/file icons
- [ ] Implement search/filter (optional enhancement)

**Deliverable**: Browsable directory tree

---

### Phase 6: Rule Management UI (Day 3-4)

**Goal**: Complete rule application functionality

#### Tasks

- [ ] Implement AvailableRulesView
  - [ ] List all rules from sources
  - [ ] Display rule status (used/unused)
  - [ ] Click to apply action
  - [ ] Multiple selection

- [ ] Implement AppliedRulesView
  - [ ] Show rules for selected directory
  - [ ] Status indicators (up-to-date/outdated)
  - [ ] Remove rule action

- [ ] Wire up apply rule flow
  - [ ] UI to service integration
  - [ ] Progress feedback
  - [ ] Success/error messages

**Deliverable**: Full rule application workflow working

---

### Phase 7: Change Detection & Updates (Day 4)

**Goal**: Implement monitoring and update mechanism

#### Tasks

- [ ] Set up file system monitoring
  - [ ] Watch ./sources directory
  - [ ] Trigger change detection on updates
  - [ ] Update UI state

- [ ] Implement change detection UI
  - [ ] Show affected applications count
  - [ ] List affected projects/directories
  - [ ] Visual indicators

- [ ] Implement Update button
  - [ ] Batch update operation
  - [ ] Progress indicator
  - [ ] Success feedback
  - [ ] Error handling for partial failures

**Deliverable**: Complete update workflow

---

### Phase 8: Polish & Testing (Day 4-5)

**Goal**: Refine UX and ensure reliability

#### Tasks

- [ ] Add app icon
- [ ] Improve UI layout and spacing
- [ ] Add keyboard shortcuts
- [ ] Implement proper empty states
- [ ] Add confirmation dialogs (delete actions)
- [ ] Write comprehensive tests
  - [ ] Service layer tests
  - [ ] ViewModel tests
  - [ ] Integration tests
- [ ] Test with real projects
- [ ] Performance testing (large directories)
- [ ] Memory leak checks
- [ ] Documentation review

**Deliverable**: Production-ready app

---

## Minimalist Implementation Strategy

### What to Include (MVP)

✅ Core functionality only
✅ Clean, simple UI
✅ Reliable persistence
✅ Change detection
✅ Batch updates
✅ Error handling

### What to Defer

⏸️ Rule editing within app (edit in external editor)
⏸️ Rule preview/content display
⏸️ Undo/redo functionality
⏸️ Advanced filtering/search
⏸️ Project grouping/tags
⏸️ Import/export configurations
⏸️ Multiple sources directories
⏸️ Custom rule templates

## Technical Decisions Summary

| Decision | Rationale |
|----------|-----------|
| Swift 6 | Latest features, strict concurrency |
| SwiftUI | Modern, declarative, macOS optimized |
| Actors | Thread-safe services |
| @Observable | Simple state management |
| JSON | Human-readable, version-controllable |
| SHA256 | Reliable change detection |
| .cursor/rules/ | Standard Cursor rules location |
| FSEvents | Native macOS file monitoring |

## Risk Mitigation

### Risk: Large directory scanning is slow

**Mitigation**:

- Implement async with progress feedback
- Add cancellation support
- Cache indexed trees
- Consider excluding common ignore patterns (.git, node_modules)

### Risk: File system operations fail

**Mitigation**:

- Comprehensive error handling
- User-friendly error messages
- Rollback capability for updates
- Validate paths before operations

### Risk: Concurrent file access issues

**Mitigation**:

- Actor isolation for services
- Proper async/await usage
- File locking where necessary

### Risk: JSON corruption

**Mitigation**:

- Atomic writes (write to temp, then move)
- Backup before major operations
- Validation on load

## Development Environment

- **IDE**: Xcode 16+
- **macOS**: 15.0+
- **Swift**: 6.0+
- **Testing**: Swift Testing framework

## Success Metrics

- [ ] Can manage 10+ projects
- [ ] Directory indexing < 2 seconds for typical project
- [ ] Zero crashes in normal operation
- [ ] All tests passing
- [ ] No strict concurrency warnings
- [ ] SwiftLint passing
- [ ] Memory usage < 100MB for typical workload

## Project Timeline

**Estimated Total**: 4-5 days for MVP

- **Day 1**: Foundation + Core Services (8-10 hours)
- **Day 2**: ViewModels + Basic UI (8-10 hours)
- **Day 3**: Tree UI + Rule Management (8-10 hours)
- **Day 4**: Change Detection + Updates (6-8 hours)
- **Day 5**: Polish + Testing (4-6 hours)

**Total Effort**: ~35-45 hours
