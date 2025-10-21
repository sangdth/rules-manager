# Rules Manager - Requirements

## Project Overview

A macOS app to manage Cursor rules and apply them to multiple projects with change tracking and synchronization capabilities.

## User Journey

### 1. Rules Source Management

- Rules are stored as `.mdc` files in `./sources` directory
- App monitors this directory for changes
- Each rule file represents a reusable configuration

### 2. Project Management

- Users can add projects they want to apply rules to
- Each project is identified by its file system path
- Projects can be added/removed from management

### 3. Directory Indexing & Visualization

- App indexes the entire directory structure of each added project
- App reads the `.gitignore` and do not index ignored directories
- Display directory tree structure in the UI
- Allow navigation through the tree

### 4. Rule Application

- Users select specific directories within a project
- Users select (or drag and drop) which rule(s) to apply to selected directories
- System tracks uniqueness using: `(directory_path, rule_name)` pair
- Multiple rules can be applied to one directory
- One rule can be applied to multiple directories

### 5. Change Detection

- Monitor `./sources` for rule file changes (edit/delete)
- Show which projects/directories are affected by changes
- Visual indication of outdated rule applications

### 6. Synchronization

- Single "Update" button to sync all changes
- Override affected rule applications with new content from sources
- Batch operation for all pending changes

## Data Persistence

- All tracking data saved in JSON format
- Persistent across app launches
- Format should be human-readable and version-controllable

## Core Requirements

### Functional Requirements

- **FR1**: Detect and track `.mdc` files from sources directory (no parsing needed)
- **FR2**: Add/remove projects for management
- **FR3**: Scan and index project directory structures
- **FR4**: Display directory tree with selection capability
- **FR5**: Apply rules to selected directories
- **FR6**: Detect changes in source rules
- **FR7**: Show affected projects when rules change
- **FR8**: Bulk update operation for all affected rules
- **FR9**: Persist tracking data to JSON

### Non-Functional Requirements

- **NFR1**: Native macOS app (Swift/SwiftUI)
- **NFR2**: Minimalist, clean UI design
- **NFR3**: Fast directory indexing (<2s for typical projects)
- **NFR4**: Reliable file system operations
- **NFR5**: Thread-safe concurrent operations

## Success Criteria

1. Can manage 10+ projects simultaneously
2. Can handle projects with 1000+ directories
3. Change detection works in real-time
4. Update operation completes reliably
5. No data loss on app restart
