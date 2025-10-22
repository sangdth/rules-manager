<!-- 3109766a-7175-461f-872c-c8cc554214c9 04ef8a2c-d852-4473-ad6c-09ea78324d37 -->
# Add JSON State View to Middle Panel

## Changes Overview

Transform the middle panel (ProjectContentView) to use a TabView with two tabs: "Tree View" (existing) and "JSON View" (new). Default to Tree View.

## Implementation Steps

### 1. Modify `ProjectContentView.swift`

Replace the direct `DirectoryTreeView` with a `TabView` containing:

- **Tree tab**: Current tree view implementation
- **JSON tab**: New JSON state view
- Use `.tabViewStyle(.automatic)` for native macOS tabs
- Default selection to tree view using `@State private var selectedTab = 0`

**Location**: `Sources/RulesManager/Views/ProjectContentView.swift`

Current structure (lines 28-52):

```swift
if let tree = viewModel.directoryTree {
    DirectoryTreeView(...)
} else {
    ProgressView()
}
```

Will become:

```swift
TabView(selection: $selectedTab) {
    // Tree View tab
    Group {
        if let tree = viewModel.directoryTree {
            DirectoryTreeView(...)
        } else {
            ProgressView()
        }
    }
    .tabItem { Label("Tree", systemImage: "folder.fill") }
    .tag(0)
    
    // JSON View tab
    JSONStateView(viewModel: viewModel)
        .tabItem { Label("JSON", systemImage: "doc.text.fill") }
        .tag(1)
}
```

### 2. Create `JSONStateView.swift`

New file: `Sources/RulesManager/Views/JSONStateView.swift`

**Contents:**

- Display JSON-encoded core state properties:
  - `projects` array
  - `rules` array  
  - `selectedProject` object
  - `selectedDirectory` object
  - `detectedAppliedRules` for current directory
- Use `ScrollView` with `Text` in `.monospaced()` font
- Pretty-print JSON with `JSONEncoder` configured:
  - `outputFormatting = [.prettyPrinted, .sortedKeys]`
- Handle encoding errors gracefully

**Structure:**

```swift
struct JSONStateView: View {
    @Bindable var viewModel: MainViewModel
    
    private var stateJSON: String {
        // Build dictionary with core state
        // Encode to JSON
        // Return formatted string
    }
    
    var body: some View {
        ScrollView {
            Text(stateJSON)
                .font(.system(.body, design: .monospaced))
                .textSelection(.enabled)
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
```

### 3. Files to Modify

- `Sources/RulesManager/Views/ProjectContentView.swift` - Add TabView wrapper
- `Sources/RulesManager/Views/JSONStateView.swift` - Create new file

### 4. Testing Checklist

- [ ] Tree view tab appears and works as before
- [ ] JSON view tab displays formatted state
- [ ] Default tab is Tree view on load
- [ ] JSON updates when state changes
- [ ] Monospaced font renders correctly
- [ ] JSON text is selectable/copyable

### To-dos

- [ ] Wrap existing DirectoryTreeView in TabView with Tree and JSON tabs
- [ ] Create JSONStateView.swift to display core app state as formatted JSON
- [ ] Test tab switching, default selection, and JSON rendering