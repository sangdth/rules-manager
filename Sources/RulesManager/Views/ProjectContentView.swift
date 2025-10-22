import SwiftUI

struct ProjectContentView: View {
    @Bindable var viewModel: MainViewModel
    let project: Project
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(project.name)
                        .font(.headline)
                        .fontWeight(.semibold)
                    Text(project.path)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
            }
            .padding(.horizontal)
            .padding(.vertical, 4)
            .background(.ultraThinMaterial)
            
            Divider()
            
            // Directory Tree
            if let tree = viewModel.directoryTree {
                DirectoryTreeView(
                    tree: tree,
                    selectedDirectory: $viewModel.selectedDirectory,
                    onSelect: { directory in
                        Task {
                            await viewModel.selectDirectory(directory)
                        }
                    },
                    onRemoveRule: { detectedRule in
                        Task {
                            await viewModel.removeDetectedRule(detectedRule)
                        }
                    },
                    onCopyToSource: { detectedRule in
                        Task {
                            await viewModel.copyDetectedRuleToSource(detectedRule)
                        }
                    }
                )
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationTitle("Directory Structure")
    }
}

