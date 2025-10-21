import SwiftUI

struct RulesPanelView: View {
    @Bindable var viewModel: MainViewModel
    let directory: DirectoryNode
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Rules for:")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(directory.name)
                        .font(.title3)
                        .fontWeight(.semibold)
                }
                Spacer()
            }
            .padding()
            .background(.ultraThinMaterial)
            
            Divider()
            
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
                        List(viewModel.rules) { rule in
                            AvailableRuleRowView(rule: rule)
                                .onTapGesture {
                                    Task {
                                        await viewModel.applyRulesToDirectory([rule])
                                    }
                                }
                        }
                        .listStyle(.plain)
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
    
    var body: some View {
        HStack {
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
            
            Image(systemName: "plus.circle")
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

