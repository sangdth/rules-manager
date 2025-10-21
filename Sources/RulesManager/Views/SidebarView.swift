import SwiftUI

struct SidebarView: View {
    @Bindable var viewModel: MainViewModel
    @State private var showingAddProject = false
    @State private var newProjectName = ""
    @State private var newProjectPath = ""
    
    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            HStack {
                Text("Rules Manager")
                    .font(.headline)
                
                Spacer()
                
                Button {
                    Task {
                        await viewModel.refreshRules()
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.borderless)
                .help("Refresh Rules")
                
                Button {
                    showingAddProject = true
                } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(.borderless)
                .help("Add Project")
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial)
            
            Divider()
            
            // Projects List
            List(selection: $viewModel.selectedProject) {
                Section("Projects") {
                    ForEach(viewModel.projects) { project in
                        ProjectRowView(project: project)
                            .tag(project)
                            .contextMenu {
                                Button("Remove", role: .destructive) {
                                    Task {
                                        await viewModel.removeProject(project)
                                    }
                                }
                            }
                    }
                }
            }
        }
        .sheet(isPresented: $showingAddProject) {
            AddProjectSheet(
                isPresented: $showingAddProject,
                onAdd: { name, path in
                    Task {
                        await viewModel.addProject(name: name, path: path)
                    }
                }
            )
        }
        .onChange(of: viewModel.selectedProject) { _, newProject in
            if let project = newProject {
                Task {
                    await viewModel.selectProject(project)
                }
            }
        }
    }
}

struct ProjectRowView: View {
    let project: Project
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(project.name)
                .font(.headline)
            Text(project.path)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    let fileSystemService = FileSystemService()
    let rulesService = RulesService(
        sourcesPath: "/tmp/sources",
        fileSystemService: fileSystemService
    )
    var vm = MainViewModel(
        rulesService: rulesService,
        projectService: ProjectService(),
        applicationService: ApplicationService(),
        persistenceService: PersistenceService(),
        fileSystemService: fileSystemService
    )
    
    return SidebarView(viewModel: vm)
}

