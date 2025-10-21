# Active Development Context

## Current Focus

- **Active Task**: Planning phase for macOS Rules Manager app
- **Status**: Planning Complete
- **Started**: October 21, 2025
- **Next Phase**: Review plan and proceed to implementation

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

## Implementation Phases

1. ✅ **Planning** - Complete
2. ⏳ **Phase 1**: Project foundation (Day 1)
3. ⏳ **Phase 2**: Core services (Day 1-2)
4. ⏳ **Phase 3**: ViewModels (Day 2)
5. ⏳ **Phase 4**: Basic UI (Day 2-3)
6. ⏳ **Phase 5**: Directory tree UI (Day 3)
7. ⏳ **Phase 6**: Rule management UI (Day 3-4)
8. ⏳ **Phase 7**: Change detection & updates (Day 4)
9. ⏳ **Phase 8**: Polish & testing (Day 4-5)

## Recent Clarifications

- **No parsing needed**: App treats `.mdc` files as opaque - just track, copy, and hash
- **.gitignore support**: Directory indexing should respect .gitignore patterns
- **Drag & drop**: UI should support drag-and-drop for applying rules

## Next Steps

1. Review the comprehensive plan with user
2. Get approval to proceed with implementation
3. Start with Phase 1: Project foundation
   - Create Xcode project
   - Set up Package.swift
   - Define data models
   - Configure strict concurrency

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
