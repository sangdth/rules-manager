import SwiftUI

struct ContentView: View {
    @Bindable var viewModel: MainViewModel
    
    var body: some View {
        NavigationSplitView(
            sidebar: {
                SidebarView(viewModel: viewModel)
            },
            content: {
                if let project = viewModel.selectedProject {
                    ProjectContentView(viewModel: viewModel, project: project)
                } else if viewModel.sourcesPath != nil {
                    RulesListView(viewModel: viewModel)
                } else {
                    EmptySelectionView()
                }
            },
            detail: {
                if let directory = viewModel.selectedDirectory {
                    RulesPanelView(viewModel: viewModel, directory: directory)
                } else {
                    Text("Select a directory to manage rules")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
            }
        )
        .navigationSplitViewStyle(.balanced)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                UpdateButton(viewModel: viewModel)
            }
        }
        .alert("Error", isPresented: .constant(viewModel.errorMessage != nil)) {
            Button("OK") {
                viewModel.errorMessage = nil
            }
        } message: {
            if let error = viewModel.errorMessage {
                Text(error)
            }
        }
        .overlay {
            if viewModel.isLoading {
                ProgressView()
                    .scaleEffect(1.5)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.ultraThinMaterial)
            }
        }
    }
}

#Preview {
    let fileSystemService = FileSystemService()
    let rulesService = RulesService(
        sourcesPath: "/tmp/sources",
        fileSystemService: fileSystemService
    )
    let vm = MainViewModel(
        rulesService: rulesService,
        projectService: ProjectService(),
        applicationService: ApplicationService(),
        persistenceService: PersistenceService(),
        fileSystemService: fileSystemService
    )
    
    return ContentView(viewModel: vm)
}

