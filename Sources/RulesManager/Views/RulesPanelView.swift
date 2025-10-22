import SwiftUI

struct RulesPanelView: View {
    @Bindable var viewModel: MainViewModel
    @State private var selectedRules: Set<Rule.ID> = []
    @State private var initialRules: Set<Rule.ID> = []
    @State private var showingSyncConfirmation = false
    
    var hasChanges: Bool {
        selectedRules != initialRules
    }
    
    var canConfirm: Bool {
        hasChanges && viewModel.selectedDirectory != nil
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Available Rules")
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    if viewModel.rules.isEmpty {
                        Text("No rules found")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("\(viewModel.rules.count) rule\(viewModel.rules.count == 1 ? "" : "s")")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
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
            .padding(.horizontal)
            .padding(.vertical, 4)
            .background(.ultraThinMaterial)
            
            Divider()
            
            // Available Rules List
            if viewModel.rules.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 48))
                        .foregroundStyle(.secondary)
                    
                    Text("No rules found in sources")
                        .font(.body)
                        .foregroundStyle(.secondary)
                    
                    if viewModel.sourcesPath == nil {
                        Text("Add a sources directory to get started")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 0) {
                    List(viewModel.rules) { rule in
                        AvailableRuleRowView(
                            rule: rule,
                            isSelected: selectedRules.contains(rule.id),
                            isInitiallyApplied: initialRules.contains(rule.id)
                        )
                        .onTapGesture {
                            if selectedRules.contains(rule.id) {
                                selectedRules.remove(rule.id)
                            } else {
                                selectedRules.insert(rule.id)
                            }
                        }
                        .pointingHandCursor()
                    }
                    .listStyle(.plain)
                    .onChange(of: viewModel.selectedDirectory) { _, newDirectory in
                        syncSelectedRulesWithDirectory(newDirectory)
                    }
                    
                    // Confirm Apply button
                    if hasChanges {
                        Divider()
                        
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                let toAdd = selectedRules.subtracting(initialRules).count
                                let toRemove = initialRules.subtracting(selectedRules).count
                                
                                if toAdd > 0 {
                                    Text("+ \(toAdd) to apply")
                                        .font(.caption)
                                        .foregroundStyle(.green)
                                }
                                if toRemove > 0 {
                                    Text("- \(toRemove) to remove")
                                        .font(.caption)
                                        .foregroundStyle(.red)
                                }
                            }
                            
                            Spacer()
                            
                            Button("Reset") {
                                selectedRules = initialRules
                            }
                            .buttonStyle(.bordered)
                            .pointingHandCursor()
                            
                            Button("Confirm Apply") {
                                Task {
                                    await viewModel.confirmApplyChanges(
                                        selectedRuleIds: selectedRules,
                                        initialRuleIds: initialRules
                                    )
                                    // After confirming, sync again with the updated directory
                                    syncSelectedRulesWithDirectory(viewModel.selectedDirectory)
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(!canConfirm)
                            .pointingHandCursor()
                        }
                        .padding()
                        .background(.ultraThinMaterial)
                    }
                }
            }
        }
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
    }
    
    // MARK: - Private Methods
    
    private func syncSelectedRulesWithDirectory(_ directory: DirectoryNode?) {
        guard let directory = directory else {
            selectedRules.removeAll()
            initialRules.removeAll()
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
            let fileName = rule.name + ".mdc"
            return detectedRuleFileNames.contains(fileName)
        }
        
        // Auto-check matching rules
        let matchingIds = Set(matchingRules.map { $0.id })
        initialRules = matchingIds
        selectedRules = matchingIds
    }
}

struct AvailableRuleRowView: View {
    let rule: Rule
    let isSelected: Bool
    let isInitiallyApplied: Bool
    
    var checkmarkColor: Color {
        if !isSelected {
            return .secondary
        }
        return isInitiallyApplied ? .green : .blue
    }
    
    var body: some View {
        HStack {
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(checkmarkColor)
                .imageScale(.large)
            
            Image(systemName: "doc.text")
                .foregroundStyle(.blue)
            
            VStack(alignment: .leading, spacing: 1) {
                Text(rule.name)
                    .font(.body)
                Text("Modified: \(rule.lastModified, style: .relative) ago")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            // Show indicator for already applied rules
            if isInitiallyApplied {
                Text("Applied")
                    .font(.caption2)
                    .foregroundStyle(.green)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.green.opacity(0.1))
                    .cornerRadius(4)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

