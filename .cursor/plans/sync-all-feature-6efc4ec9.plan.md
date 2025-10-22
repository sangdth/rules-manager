<!-- 6efc4ec9-4be7-47a0-ab75-0ffc5de75c0d 3771770d-038b-4e4d-acfb-fe50789cd60e -->
# Sync All Feature Implementation

## Overview

Add a "Sync All" button next to the "Available Rules" header that syncs all tracked rule applications across all projects, with a confirmation dialog before proceeding.

## Changes Required

### 1. Update RulesPanelView (UI)

**File**: `Sources/RulesManager/Views/RulesPanelView.swift`

Add green "Sync All" button to header section:

- Position button to the right of "Available Rules" text using `HStack` with `Spacer()`
- Use `.borderedProminent` button style with green tint color
- Add state variable `showingSyncConfirmation: Bool` for dialog
- Disable button when `viewModel.rules.isEmpty` (no source rules available)
- Add confirmation dialog using `.confirmationDialog` modifier

**Current header (lines 19-36)**:

```swift
HStack {
    VStack(alignment: .leading, spacing: 4) {
        Text("Available Rules")
        // ...
    }
    Spacer()
}
```

**Add button before closing HStack**:

```swift
HStack {
    VStack(alignment: .leading, spacing: 4) {
        Text("Available Rules")
        // ...
    }
    Spacer()
    Button("Sync All") {
        showingSyncConfirmation = true
    }
    .buttonStyle(.borderedProminent)
    .tint(.green)
    .disabled(viewModel.rules.isEmpty)
    .pointingHandCursor()
}
```

**Add confirmation dialog** after main VStack:

```swift
.confirmationDialog(
    "Sync All Rules",
    isPresented: $showingSyncConfirmation,
    titleVisibility: .visible
) {
    Button("Sync All Projects") {
        Task {
            await viewModel.syncAllTrackedRules()
        }
    }
    Button("Cancel", role: .cancel) {}
} message: {
    Text("This will override all tracked rules in all projects with the current versions from your sources directory.")
}
```

### 2. Add ViewModel Method

**File**: `Sources/RulesManager/ViewModels/MainViewModel.swift`

Add new async method `syncAllTrackedRules()` after `updateAllAffected()` (around line 508):

```swift
/// Sync all tracked rule applications across all projects
func syncAllTrackedRules() async {
    errorMessage = nil
    isLoading = true
    
    // Get all applications across all projects
    let allApplications = await applicationService.getAllApplications()
    
    guard !allApplications.isEmpty else {
        isLoading = false
        return
    }
    
    // Group by rule name for efficient lookup
    let appsByRule = Dictionary(grouping: allApplications, by: { $0.ruleName })
    
    var syncedCount = 0
    var skippedCount = 0
    
    for (ruleName, apps) in appsByRule {
        // Find the current rule in sources
        guard let rule = await rulesService.getRule(named: ruleName) else {
            // Rule no longer exists in sources, skip it
            skippedCount += apps.count
            continue
        }
        
        do {
            // Update all applications for this rule
            try await applicationService.updateApplications(apps, newHash: rule.contentHash)
            
            // Copy updated rule to each directory
            for app in apps {
                // Find project to get IDE config
                guard let project = projects.first(where: { $0.id == app.projectId }) else {
                    continue
                }
                
                let destPath = app.directoryPath + "/" + project.ideConfig.rulesFolder
                try await fileSystemService.copyRuleToDirectory(
                    rule: rule,
                    destination: destPath
                )
                syncedCount += 1
            }
        } catch {
            errorMessage = "Failed to sync \(ruleName): \(error.localizedDescription)"
            isLoading = false
            return
        }
    }
    
    isLoading = false
    
    // Refresh current project if one is selected
    if let currentProject = selectedProject {
        await selectProject(currentProject)
    }
    
    await saveState()
    
    // Optional: Show success message or log
    print("Synced \(syncedCount) applications, skipped \(skippedCount)")
}
```

## Implementation Notes

- The button is always visible but disabled when no source rules exist
- Confirmation dialog clearly states it will override ALL tracked rules
- Method handles missing source rules gracefully by skipping them
- Updates tracking records with new hashes and timestamps
- Refreshes UI for currently selected project after sync
- Uses existing service methods (`updateApplications`, `copyRuleToDirectory`)
- Loading indicator shows during sync operation
- Error handling stops at first failure and shows message

## Testing Approach

Manual testing scenarios:

1. No source rules → button disabled
2. No tracked applications → sync completes immediately (no-op)
3. All rules exist → all applications synced successfully
4. Some rules missing from sources → those apps skipped, others synced
5. Cancel confirmation → no action taken
6. Sync with project selected → tree refreshes to show updated state

### To-dos

- [ ] Add 'Sync All' button to RulesPanelView header with confirmation dialog
- [ ] Implement syncAllTrackedRules() method in MainViewModel
- [ ] Manual testing of sync functionality across multiple scenarios
