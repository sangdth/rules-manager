import SwiftUI

struct DirectoryTreeView: View {
    let tree: DirectoryNode
    @Binding var selectedDirectory: DirectoryNode?
    let onSelect: (DirectoryNode) -> Void
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                DirectoryNodeRowView(
                    node: tree,
                    level: 0,
                    selectedDirectory: $selectedDirectory,
                    onSelect: onSelect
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
    
    @State private var isExpanded = true
    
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
                .opacity(node.children.isEmpty ? 0 : 1)
                .disabled(node.children.isEmpty)
                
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
            
            // Children
            if isExpanded {
                ForEach(node.children) { child in
                    DirectoryNodeRowView(
                        node: child,
                        level: level + 1,
                        selectedDirectory: $selectedDirectory,
                        onSelect: onSelect
                    )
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
                        isDirectory: true
                    )
                ],
                isDirectory: true
            )
        ],
        isDirectory: true
    )
    
    DirectoryTreeView(
        tree: sampleTree,
        selectedDirectory: .constant(nil),
        onSelect: { _ in }
    )
}

