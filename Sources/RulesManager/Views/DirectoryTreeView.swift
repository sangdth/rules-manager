import SwiftUI

struct DirectoryTreeView: View {
    let tree: DirectoryNode
    @Binding var selectedDirectory: DirectoryNode?
    let onSelect: (DirectoryNode) -> Void
    let onRemoveRule: (RuleApplication) -> Void
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                DirectoryNodeRowView(
                    node: tree,
                    level: 0,
                    selectedDirectory: $selectedDirectory,
                    onSelect: onSelect,
                    onRemoveRule: onRemoveRule
                )
            }
            .padding()
        }
    }
}

struct DirectoryNodeRowView: View {
    let node: DirectoryNode
    let level: Int
    @Binding var selectedDirectory: DirectoryNode?
    let onSelect: (DirectoryNode) -> Void
    let onRemoveRule: (RuleApplication) -> Void
    
    @State private var isExpanded = true
    
    var hasChildrenOrRules: Bool {
        !node.children.isEmpty || !node.appliedRules.isEmpty
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            // Current node
            HStack(spacing: 0) {
                // Chevron button for expand/collapse
                Button {
                    isExpanded.toggle()
                } label: {
                    Image(systemName: node.isDirectory ? 
                          (isExpanded ? "chevron.down" : "chevron.right") : "doc")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 20, height: 20)
                }
                .buttonStyle(.plain)
                .opacity(hasChildrenOrRules ? 1 : 0)
                .disabled(!hasChildrenOrRules)
                
                // Selection button (folder/file row)
                Button {
                    if node.isDirectory {
                        onSelect(node)
                        selectedDirectory = node
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: node.isDirectory ? "folder.fill" : "doc.fill")
                            .foregroundStyle(node.isDirectory ? .blue : .secondary)
                        
                        Text(node.name)
                            .font(.body)
                        
                        // Badge showing applied rules count
                        if !node.appliedRules.isEmpty {
                            Text("\(node.appliedRules.count)")
                                .font(.caption2)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.blue)
                                .cornerRadius(10)
                        }
                    }
                    .padding(.vertical, 4)
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        selectedDirectory?.id == node.id ?
                        Color.accentColor.opacity(0.2) : Color.clear
                    )
                    .cornerRadius(6)
                }
                .buttonStyle(.plain)
            }
            .padding(.leading, CGFloat(level * 20))
            
            // Applied rules (shown when expanded)
            if isExpanded && node.isDirectory && !node.appliedRules.isEmpty {
                ForEach(node.appliedRules) { application in
                    AppliedRuleInTreeView(
                        application: application,
                        level: level + 1,
                        onRemove: onRemoveRule
                    )
                }
            }
            
            // Children directories
            if isExpanded {
                ForEach(node.children) { child in
                    DirectoryNodeRowView(
                        node: child,
                        level: level + 1,
                        selectedDirectory: $selectedDirectory,
                        onSelect: onSelect,
                        onRemoveRule: onRemoveRule
                    )
                }
            }
        }
    }
}

struct AppliedRuleInTreeView: View {
    let application: RuleApplication
    let level: Int
    let onRemove: (RuleApplication) -> Void
    
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "checkmark.circle.fill")
                .font(.caption)
                .foregroundStyle(.green)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(application.ruleName)
                    .font(.callout)
                    .foregroundStyle(.primary)
                
                Text("Applied \(application.appliedDate, style: .relative) ago")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .padding(.leading, CGFloat(level * 20))
        .contentShape(Rectangle())
        .contextMenu {
            Button("Remove", role: .destructive) {
                onRemove(application)
            }
        }
    }
}

#Preview {
    let sampleTree = DirectoryNode(
        id: UUID(),
        path: "/test",
        name: "test-project",
        children: [
            DirectoryNode(
                id: UUID(),
                path: "/test/src",
                name: "src",
                children: [
                    DirectoryNode(
                        id: UUID(),
                        path: "/test/src/components",
                        name: "components",
                        children: [],
                        isDirectory: true,
                        appliedRules: []
                    )
                ],
                isDirectory: true,
                appliedRules: []
            )
        ],
        isDirectory: true,
        appliedRules: []
    )
    
    DirectoryTreeView(
        tree: sampleTree,
        selectedDirectory: .constant(nil),
        onSelect: { _ in },
        onRemoveRule: { _ in }
    )
}

