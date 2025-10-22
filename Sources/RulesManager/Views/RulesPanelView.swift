import SwiftUI

struct RulesPanelView: View {
    @Bindable var viewModel: MainViewModel
    @State private var selectedRules: Set<Rule.ID> = []
    
    var canApplyRules: Bool {
        !selectedRules.isEmpty && viewModel.selectedDirectory != nil
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Available Rules")
                        .font(.title3)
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
            }
            .padding()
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
                            .disabled(!canApplyRules)
                        }
                        .padding()
                        .background(.ultraThinMaterial)
                    }
                }
            }
        }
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

