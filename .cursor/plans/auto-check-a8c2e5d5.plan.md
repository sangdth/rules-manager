<!-- a8c2e5d5-61e7-4a0f-b394-1b9a1e02e465 a2bf9445-bda2-4be4-abfd-e30b4decc9dd -->
# Auto-check Applied Rules in Right Panel

## Problem

Currently when a directory is selected, the right panel shows all available rules as unchecked, even if some rules are already applied to that directory. Users can't see which rules are already present or easily remove them.

## Solution

Auto-check rules in the right panel when their filename matches detected rules in the selected directory (for `appliedByUs` and `manuallyAdded` statuses). Users can uncheck to remove.

## Implementation

### 1. Update `RulesPanelView` State Management

**File:** `Sources/RulesManager/Views/RulesPanelView.swift`

Current behavior:

- `selectedRules` state is manually controlled by user taps
- No synchronization with detected rules when directory changes

New behavior:

- When `selectedDirectory` changes, auto-populate `selectedRules` with matching rules
- Track which rules were "auto-checked" vs "manually checked" to handle removal differently
- When user unchecks an auto-checked rule, trigger removal action

**Changes:**

```swift
@State private var selectedRules: Set<Rule.ID> = []
@State private var autoCheckedRules: Set<Rule.ID> = []  // NEW: Track auto-checked rules

// Add onChange modifier to sync when directory changes
.onChange(of: viewModel.selectedDirectory) { oldValue, newValue in
    syncSelectedRulesWithDirectory(newValue)
}

private func syncSelectedRulesWithDirectory(_ directory: DirectoryNode?) {
    guard let directory = directory else {
        selectedRules.removeAll()
        autoCheckedRules.removeAll()
        return
    }
    
    // Find detected rules with .appliedByUs or .manuallyAdded status
    let detectedRuleFileNames = directory.detectedRules
        .filter { detectedRule in
            switch detectedRule.status {
            case .appliedByUs, .manuallyAdded:
                return true
            case .missing:
                return false
            }
        }
        .map { $0.fileName }
    
    // Match against available rules by filename
    let matchingRules = viewModel.rules.filter { rule in
        detectedRuleFileNames.contains(rule.name + ".mdc")
    }
    
    // Auto-check matching rules
    let matchingIds = Set(matchingRules.map { $0.id })
    autoCheckedRules = matchingIds
    selectedRules.formUnion(matchingIds)
}
```

### 2. Handle Unchecking to Remove Rules

**File:** `Sources/RulesManager/Views/RulesPanelView.swift`

Update the tap gesture handler to detect when auto-checked rules are unchecked:

```swift
.onTapGesture {
    if selectedRules.contains(rule.id) {
        // User is unchecking
        if autoCheckedRules.contains(rule.id) {
            // This was auto-checked, trigger removal
            Task {
                await viewModel.removeRuleFromDirectory(rule)
                autoCheckedRules.remove(rule.id)
            }
        }
        selectedRules.remove(rule.id)
    } else {
        // User is checking
        selectedRules.insert(rule.id)
    }
}
```

### 3. Add Removal Method to `MainViewModel`

**File:** `Sources/RulesManager/ViewModels/MainViewModel.swift`

Add method to remove a rule from the currently selected directory:

```swift
/// Remove a rule from the selected directory
func removeRuleFromDirectory(_ rule: Rule) async {
    guard let project = selectedProject,
          let directory = selectedDirectory else {
        return
    }
    
    errorMessage = nil
    
    // Find the detected rule matching this source rule
    guard let detectedRule = directory.detectedRules.first(where: { 
        $0.fileName == rule.name + ".mdc" || $0.fileName == rule.name
    }) else {
        return
    }
    
    do {
        // Handle based on status
        switch detectedRule.status {
        case .appliedByUs(let application):
            // Remove from tracking
            try await applicationService.removeApplication(id: application.id)
            
            // Delete the file
            let filePath = directory.path + "/" + project.ideConfig.rulesFolder + "/" + detectedRule.fileName
            try await fileSystemService.deleteFile(at: filePath)
            
        case .manuallyAdded:
            // Just delete the file (not tracked by us)
            let filePath = directory.path + "/" + project.ideConfig.rulesFolder + "/" + detectedRule.fileName
            try await fileSystemService.deleteFile(at: filePath)
            
        case .missing:
            // Already missing, nothing to do
            break
        }
        
        // Rebuild directory tree to reflect removal
        await selectProject(project)
        
        await saveState()
    } catch {
        errorMessage = error.localizedDescription
    }
}
```

### 4. Add File Deletion to `FileSystemService`

**File:** `Sources/RulesManager/Services/FileSystemService.swift`

Add method to delete a file:

```swift
func deleteFile(at path: String) async throws {
    let url = URL(fileURLWithPath: path)
    try FileManager.default.removeItem(at: url)
}
```

**File:** `Sources/RulesManager/Services/Protocols/FileSystemServiceProtocol.swift`

Add to protocol:

```swift
func deleteFile(at path: String) async throws
```

### 5. Visual Indicator for Auto-checked Rules

**File:** `Sources/RulesManager/Views/RulesPanelView.swift`

Optionally add subtle visual indicator to show which rules are auto-checked vs manually selected:

```swift
struct AvailableRuleRowView: View {
    let rule: Rule
    let isSelected: Bool
    let isAutoChecked: Bool  // NEW parameter
    
    var body: some View {
        HStack {
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(isSelected ? (isAutoChecked ? .green : .blue) : .secondary)
                .imageScale(.large)
            
            // ... rest of the view
        }
    }
}
```

Green checkmark for auto-checked (already applied), blue for manually selected (will be applied).

### 6. Update Apply Button Logic

**File:** `Sources/RulesManager/Views/RulesPanelView.swift`

Update "Apply Selected" button to only apply newly selected rules (not auto-checked ones):

```swift
Button("Apply Selected") {
    Task {
        // Only apply rules that aren't auto-checked
        let newRulesToApply = selectedRules.subtracting(autoCheckedRules)
        let rulesToApply = viewModel.rules.filter { newRulesToApply.contains($0.id) }
        
        if !rulesToApply.isEmpty {
            await viewModel.applyRulesToDirectory(rulesToApply)
        }
        
        // Keep auto-checked rules selected, clear manually selected
        selectedRules = autoCheckedRules
    }
}
```

## Testing Strategy

1. **Manual Testing:**

   - Select directory with existing rules → should auto-check matching rules
   - Uncheck auto-checked rule → should remove file and tracking
   - Check new rule → should apply when "Apply Selected" clicked
   - Select different directory → should update checked rules

2. **Edge Cases:**

   - Directory with no rules → no auto-checks
   - Rule file exists but not in sources → should still auto-check if filename matches
   - Multiple directories with same rule → each directory tracks independently

## Files to Modify

1. `Sources/RulesManager/Views/RulesPanelView.swift` - Main logic changes
2. `Sources/RulesManager/ViewModels/MainViewModel.swift` - Add `removeRuleFromDirectory()`
3. `Sources/RulesManager/Services/FileSystemService.swift` - Add `deleteFile()`
4. `Sources/RulesManager/Services/Protocols/FileSystemServiceProtocol.swift` - Add protocol method

## Success Criteria

- ✅ Selecting a directory auto-checks matching rules in right panel
- ✅ Green checkmark indicates rule is already applied
- ✅ Blue checkmark indicates rule will be applied
- ✅ Unchecking auto-checked rule removes it from directory
- ✅ Checking new rule and clicking "Apply Selected" applies it
- ✅ Switching directories updates checked state correctly
- ✅ Type checking passes

### To-dos

- [ ] Add onChange handler in RulesPanelView to sync selectedRules with directory.detectedRules when directory changes
- [ ] Add autoCheckedRules state to track which rules were auto-selected vs manually selected
- [ ] Update tap gesture handler to detect unchecking auto-checked rules and trigger removal
- [ ] Add removeRuleFromDirectory() method to MainViewModel to handle rule removal
- [ ] Add deleteFile() method to FileSystemService and protocol
- [ ] Update AvailableRuleRowView to show green vs blue checkmarks for auto-checked vs manual
- [ ] Update Apply Selected button to only apply newly selected rules, not auto-checked ones
- [ ] Test complete flow: select directory, verify auto-check, uncheck to remove, check new rule to apply