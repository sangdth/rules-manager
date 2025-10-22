# Auto-check Applied Rules Implementation Summary

## Date: October 22, 2025

## Overview

Implemented automatic rule checking in the right panel based on detected rules in the selected directory, with batch apply/remove functionality and "copy to source" feature for externally added rules.

## Key Features

### 1. Auto-check Matching Rules

When a directory is selected, the right panel automatically checks rules whose filename matches detected rules in that directory (for `appliedByUs` and `manuallyAdded` statuses).

**Matching Logic:**
- Compares rule names from source with detected rule filenames
- Adds `.mdc` extension when matching
- Only matches rules with `.appliedByUs` or `.manuallyAdded` status
- Ignores `.missing` status

### 2. Staging Changes

Users can check/uncheck rules to stage changes without immediate application:

- **Initial state:** Auto-checked rules represent current directory state
- **User changes:** Check additional rules or uncheck existing ones
- **Visual feedback:** Counters show "+X to apply" and "-X to remove"
- **Reset:** Button to revert all changes back to initial state

### 3. Batch Apply with Confirmation

"Confirm Apply" button replaces "Apply Selected":

- Applies newly checked rules (additions)
- Removes unchecked rules (removals)
- Both operations in a single transaction
- Only enabled when changes are staged

### 4. Copy to Source Feature

For manually added rules (rules in project but not in source):

- Right-click context menu shows "Copy to Source"
- Copies rule file from project to source directory
- Automatically reloads source rules
- Tracks the rule after copying (converts from `manuallyAdded` to `appliedByUs`)

### 5. Visual Indicators

**Checkmark Colors:**
- **Green:** Rule already applied in directory
- **Blue:** New rule to be applied
- **Gray:** Not selected

**Badges:**
- "Applied" badge on already-applied rules in list

## Implementation Details

### Service Layer

#### FileSystemService

Added two new methods:

```swift
func deleteFile(at path: String) async throws
func copyFile(from sourcePath: String, to destinationPath: String) async throws
```

Both with proper error handling, directory creation, and file existence checks.

#### Protocol Updates

Updated `FileSystemServiceProtocol` to include new methods.

### ViewModel Layer

#### MainViewModel

**New Methods:**

1. `confirmApplyChanges(selectedRuleIds:initialRuleIds:)`: Batch apply and remove
   - Calculates additions and removals using set operations
   - Applies new rules sequentially
   - Removes unchecked rules sequentially
   - Rebuilds directory tree after all changes

2. `copyDetectedRuleToSource(_:)`: Copy rule from project to source
   - Copies file using FileSystemService
   - Reloads source rules
   - Tracks newly copied rule if it was manually added
   - Rebuilds directory tree

3. `removeRuleFromDirectory(_:)`: Private helper for removal
   - Handles both tracked and manually added rules
   - Removes from tracking if tracked
   - Deletes file from filesystem
   - Handles missing files gracefully

### UI Layer

#### RulesPanelView

**State Management:**

```swift
@State private var selectedRules: Set<Rule.ID> = []      // Current selections
@State private var initialRules: Set<Rule.ID> = []       // Initial state
```

**Key Methods:**

- `syncSelectedRulesWithDirectory(_:)`: Auto-check rules on directory change
  - Filters detected rules by status
  - Matches by filename
  - Sets both `initialRules` and `selectedRules`

**UI Changes:**

- onChange handler triggers sync on directory change
- Counter shows staged additions and removals
- "Reset" button restores initial state
- "Confirm Apply" button applies batch changes

#### AvailableRuleRowView

Enhanced to show applied status:

- `isInitiallyApplied` parameter
- Conditional checkmark color (green vs blue)
- "Applied" badge for already-applied rules

#### DirectoryTreeView

Added "Copy to Source" feature:

- New `onCopyToSource` callback parameter
- Context menu for manually added rules
- Callback propagated through all components

## Files Modified

1. `Sources/RulesManager/Services/FileSystemService.swift`
2. `Sources/RulesManager/Services/Protocols/FileSystemServiceProtocol.swift`
3. `Sources/RulesManager/ViewModels/MainViewModel.swift`
4. `Sources/RulesManager/Views/RulesPanelView.swift`
5. `Sources/RulesManager/Views/DirectoryTreeView.swift`
6. `Sources/RulesManager/Views/ProjectContentView.swift`

## User Workflow

### Typical Usage

1. **Select directory** → Rules automatically check based on existing rules
2. **Review checkmarks:**
   - Green: Already applied
   - Blue: New selections
3. **Make changes:**
   - Check additional rules to apply
   - Uncheck rules to remove
4. **Review counters:**
   - "+X to apply" shows additions
   - "-X to remove" shows removals
5. **Confirm or Reset:**
   - "Confirm Apply" applies all changes
   - "Reset" reverts to initial state

### Copy External Rules

1. **Find manually added rule** (orange icon in tree)
2. **Right-click** → "Copy to Source"
3. **Rule copied** to source directory
4. **Auto-tracked** and becomes "applied by us"
5. **Available** for application to other directories

## Benefits

### User Experience

- **Clear feedback:** Visual indicators show current vs future state
- **Safe operations:** No accidental deletions with staging
- **Efficient:** Batch operations reduce repetitive actions
- **Flexible:** Manage external rules without manual copying

### Code Quality

- **Type-safe:** All operations use proper Swift types
- **Error handling:** Graceful failure with user feedback
- **Testable:** Clean separation of concerns
- **Maintainable:** Well-documented methods

## Testing Recommendations

1. **Directory Selection:**
   - Select directory with existing rules → verify auto-check
   - Select directory without rules → verify empty state
   - Switch between directories → verify state updates

2. **Staging Changes:**
   - Check new rule → verify counter shows "+1 to apply"
   - Uncheck existing rule → verify counter shows "-1 to remove"
   - Reset button → verify state reverts

3. **Batch Apply:**
   - Apply multiple new rules → verify all copied
   - Remove multiple rules → verify all deleted
   - Mix of additions and removals → verify both work

4. **Copy to Source:**
   - Find manually added rule → copy to source
   - Verify file exists in source
   - Verify rule is tracked
   - Verify can apply to other directories

5. **Edge Cases:**
   - No source directory configured
   - File permissions issues
   - Concurrent modifications
   - Missing files

## Future Enhancements

- Drag-and-drop for bulk rule application
- Undo/redo for rule operations
- Diff view before applying changes
- Bulk copy to source for multiple rules
- Search/filter in rules panel

