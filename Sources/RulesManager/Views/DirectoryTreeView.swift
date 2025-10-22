import SwiftUI

struct DirectoryTreeView: View {
    let tree: DirectoryNode
    @Binding var selectedDirectory: DirectoryNode?
    let onSelect: (DirectoryNode) -> Void
    let onRemoveRule: (DetectedAppliedRule) -> Void
    let onCopyToSource: (DetectedAppliedRule) -> Void
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                DirectoryNodeRowView(
                    node: tree,
                    level: 0,
                    selectedDirectory: $selectedDirectory,
                    onSelect: onSelect,
                    onRemoveRule: onRemoveRule,
                    onCopyToSource: onCopyToSource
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
    let onRemoveRule: (DetectedAppliedRule) -> Void
    let onCopyToSource: (DetectedAppliedRule) -> Void
    
    @State private var isExpanded = true
    
    var hasChildrenOrRules: Bool {
        !node.children.isEmpty || !node.detectedRules.isEmpty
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
                .pointingHandCursor()
                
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
                        
                        // Badge showing detected rules count
                        if !node.detectedRules.isEmpty {
                            Text("\(node.detectedRules.count)")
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
                .pointingHandCursor()
            }
            .padding(.leading, CGFloat(level * 20))
            
            // Detected rules (shown when expanded)
            if isExpanded && node.isDirectory && !node.detectedRules.isEmpty {
                ForEach(node.detectedRules) { detectedRule in
                    DetectedRuleInTreeView(
                        rule: detectedRule,
                        level: level + 1,
                        onRemove: onRemoveRule,
                        onCopyToSource: onCopyToSource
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
                        onRemoveRule: onRemoveRule,
                        onCopyToSource: onCopyToSource
                    )
                }
            }
        }
    }
}

struct DetectedRuleInTreeView: View {
    let rule: DetectedAppliedRule
    let level: Int
    let onRemove: (DetectedAppliedRule) -> Void
    let onCopyToSource: (DetectedAppliedRule) -> Void
    
    var statusIcon: some View {
        Group {
            switch rule.status {
            case .appliedByUs:
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            case .manuallyAdded:
                Image(systemName: "questionmark.circle.fill")
                    .foregroundStyle(.orange)
            case .missing:
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
            }
        }
        .font(.caption)
    }
    
    var statusDescription: String {
        switch rule.status {
        case .appliedByUs(let app):
            let formatter = RelativeDateTimeFormatter()
            formatter.unitsStyle = .abbreviated
            return "Applied " + formatter.localizedString(for: app.appliedDate, relativeTo: Date())
        case .manuallyAdded:
            return "Manually added"
        case .missing:
            return "File missing"
        }
    }
    
    var body: some View {
        HStack(spacing: 6) {
            statusIcon
            
            VStack(alignment: .leading, spacing: 2) {
                Text(rule.fileName.replacingOccurrences(of: ".mdc", with: ""))
                    .font(.callout)
                    .foregroundStyle(.primary)
                
                Text(statusDescription)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .padding(.leading, CGFloat(level * 20))
        .contentShape(Rectangle())
        .pointingHandCursor()
        .contextMenu {
            if case .appliedByUs = rule.status {
                Button("Remove", role: .destructive) {
                    onRemove(rule)
                }
            }
            
            if case .manuallyAdded = rule.status {
                Button("Copy to Source") {
                    onCopyToSource(rule)
                }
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
                        detectedRules: []
                    )
                ],
                isDirectory: true,
                detectedRules: []
            )
        ],
        isDirectory: true,
        detectedRules: []
    )
    
    DirectoryTreeView(
        tree: sampleTree,
        selectedDirectory: .constant(nil),
        onSelect: { _ in },
        onRemoveRule: { _ in },
        onCopyToSource: { _ in }
    )
}

