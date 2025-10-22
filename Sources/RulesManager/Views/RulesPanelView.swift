import SwiftUI

struct RulesPanelView: View {
    @Bindable var viewModel: MainViewModel
    let directory: DirectoryNode?
    @State private var selectedRules: Set<Rule.ID> = []
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    if let directory = directory {
                        Text("Rules for:")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(directory.name)
                            .font(.title3)
                            .fontWeight(.semibold)
                    } else {
                        Text("Available Rules")
                            .font(.title3)
                            .fontWeight(.semibold)
                        Text("Select a directory to apply rules")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }
            .padding()
            .background(.ultraThinMaterial)
            
            Divider()
            
            if directory != nil {
                // Show both applied and available rules when directory is selected
                HSplitView {
                    // Applied Rules
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Applied Rules")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        if viewModel.appliedRules.isEmpty {
                            Text("No rules applied yet")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else {
                            List {
                                ForEach(viewModel.appliedRules) { application in
                                    AppliedRuleRowView(application: application)
                                        .contextMenu {
                                            Button("Remove", role: .destructive) {
                                                Task {
                                                    await viewModel.removeRuleApplication(application)
                                                }
                                            }
                                        }
                                }
                            }
                            .listStyle(.plain)
                        }
                    }
                    
                    Divider()
                    
                    // Available Rules
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Available Rules")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        if viewModel.rules.isEmpty {
                            Text("No rules found in sources")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else {
                            VStack(spacing: 0) {
                                List(viewModel.rules) { rule in
                                    AvailableRuleRowView(
                                        rule: rule,
                                        isSelected: selectedRules.contains(rule.id)
                                    )
                                    .onTapGesture {
                                        if selectedRules.contains(rule.id) {
                                            selectedRules.remove(rule.id)
                                        } else {
                                            selectedRules.insert(rule.id)
                                        }
                                    }
                                }
                                .listStyle(.plain)
                                
                                // Apply Selected button
                                if !selectedRules.isEmpty {
                                    Divider()
                                    
                                    HStack {
                                        Text("\(selectedRules.count) rule\(selectedRules.count == 1 ? "" : "s") selected")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        
                                        Spacer()
                                        
                                        Button("Clear") {
                                            selectedRules.removeAll()
                                        }
                                        .buttonStyle(.bordered)
                                        
                                        Button("Apply Selected") {
                                            Task {
                                                let rulesToApply = viewModel.rules.filter { selectedRules.contains($0.id) }
                                                await viewModel.applyRulesToDirectory(rulesToApply)
                                                selectedRules.removeAll()
                                            }
                                        }
                                        .buttonStyle(.borderedProminent)
                                    }
                                    .padding()
                                    .background(.ultraThinMaterial)
                                }
                            }
                        }
                    }
                }
            } else {
                // Show only available rules when no directory is selected
                VStack(alignment: .leading, spacing: 8) {
                    Text("Available Rules")
                        .font(.headline)
                        .padding(.horizontal)
                    
                    if viewModel.rules.isEmpty {
                        Text("No rules found in sources")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        VStack(spacing: 0) {
                            List(viewModel.rules) { rule in
                                AvailableRuleRowView(
                                    rule: rule,
                                    isSelected: selectedRules.contains(rule.id)
                                )
                                .onTapGesture {
                                    if selectedRules.contains(rule.id) {
                                        selectedRules.remove(rule.id)
                                    } else {
                                        selectedRules.insert(rule.id)
                                    }
                                }
                            }
                            .listStyle(.plain)
                            
                            // Apply Selected button
                            if !selectedRules.isEmpty {
                                Divider()
                                
                                HStack {
                                    Text("\(selectedRules.count) rule\(selectedRules.count == 1 ? "" : "s") selected")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    
                                    Spacer()
                                    
                                    Button("Clear") {
                                        selectedRules.removeAll()
                                    }
                                    .buttonStyle(.bordered)
                                    
                                    Button("Apply Selected") {
                                        Task {
                                            let rulesToApply = viewModel.rules.filter { selectedRules.contains($0.id) }
                                            await viewModel.applyRulesToDirectory(rulesToApply)
                                            selectedRules.removeAll()
                                        }
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .disabled(true)
                                }
                                .padding()
                                .background(.ultraThinMaterial)
                            }
                        }
                    }
                }
            }
        }
    }
}

struct AppliedRuleRowView: View {
    let application: RuleApplication
    
    var body: some View {
        HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(application.ruleName)
                    .font(.body)
                Text("Applied: \(application.appliedDate, style: .relative) ago")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

struct AvailableRuleRowView: View {
    let rule: Rule
    let isSelected: Bool
    
    var body: some View {
        HStack {
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(isSelected ? .blue : .secondary)
                .imageScale(.large)
            
            Image(systemName: "doc.text")
                .foregroundStyle(.blue)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(rule.name)
                    .font(.body)
                Text("Modified: \(rule.lastModified, style: .relative) ago")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

