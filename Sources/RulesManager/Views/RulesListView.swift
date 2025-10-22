import SwiftUI

struct RulesListView: View {
    @Bindable var viewModel: MainViewModel
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Available Rules")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text("\(viewModel.rules.count) rules")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                Button {
                    Task {
                        await viewModel.refreshRules()
                    }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .disabled(viewModel.isLoading)
                .pointingHandCursor()
            }
            .padding()
            .background(.ultraThinMaterial)
            
            Divider()
            
            // Rules List
            if viewModel.rules.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 60))
                        .foregroundStyle(.secondary)
                    
                    Text("No Rules Found")
                        .font(.title3)
                        .fontWeight(.semibold)
                    
                    Text("Add .mdc or .md files to your sources directory")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(viewModel.rules) { rule in
                        RuleRowView(rule: rule)
                    }
                }
                .listStyle(.inset)
            }
        }
    }
}

struct RuleRowView: View {
    let rule: Rule
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: rule.name.hasSuffix(".md") ? "doc.text" : "doc.richtext")
                    .foregroundStyle(.blue)
                
                Text(rule.name)
                    .font(.body)
                    .fontWeight(.medium)
                
                Spacer()
                
                Text(rule.path.split(separator: "/").last.map(String.init) ?? "")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color(nsColor: .controlBackgroundColor))
                    .cornerRadius(4)
            }
            
            HStack {
                Text(rule.path)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                
                Spacer()
                
                Text(formatDate(rule.lastModified))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
        .pointingHandCursor()
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

#Preview {
    @Previewable @State var vm = {
        let fileSystemService = FileSystemService()
        let rulesService = RulesService(
            fileSystemService: fileSystemService
        )
        let viewModel = MainViewModel(
            rulesService: rulesService,
            projectService: ProjectService(),
            applicationService: ApplicationService(),
            persistenceService: PersistenceService(),
            fileSystemService: fileSystemService
        )
        
        // Mock some rules
        viewModel.rules = [
            Rule(id: UUID(), name: "typescript-rules", path: "/sources/typescript-rules.mdc", contentHash: "abc123", lastModified: Date().addingTimeInterval(-3600)),
            Rule(id: UUID(), name: "swift-rules", path: "/sources/swift-rules.mdc", contentHash: "def456", lastModified: Date().addingTimeInterval(-7200)),
            Rule(id: UUID(), name: "readme", path: "/sources/readme.md", contentHash: "ghi789", lastModified: Date()),
        ]
        
        return viewModel
    }()
    
    RulesListView(viewModel: vm)
        .frame(width: 400, height: 600)
}

