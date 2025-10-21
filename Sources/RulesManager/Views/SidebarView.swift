import SwiftUI

struct SidebarView: View {
    @Bindable var viewModel: MainViewModel
    @State private var showingAddProject = false
    @State private var showingSourcesPicker = false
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
                .disabled(viewModel.sourcesPath == nil)
                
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
            
            // Sources Path Section
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Rules Source")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Spacer()
                    
                    if viewModel.sourcesPath != nil {
                        Button {
                            Task {
                                await viewModel.removeSourcesPath()
                            }
                        } label: {
                            Image(systemName: "xmark.circle")
                        }
                        .buttonStyle(.borderless)
                        .help("Remove Sources Directory")
                    }
                    
                    Button {
                        showingSourcesPicker = true
                    } label: {
                        Image(systemName: viewModel.sourcesPath == nil ? "folder.badge.plus" : "folder.badge.gearshape")
                    }
                    .buttonStyle(.borderless)
                    .help(viewModel.sourcesPath == nil ? "Set Sources Directory" : "Change Sources Directory")
                }
                
                if let sourcesPath = viewModel.sourcesPath {
                    Text(sourcesPath)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                } else {
                    Text("No sources directory set")
                        .font(.caption2)
                        .foregroundStyle(.red)
                        .italic()
                }
                
                Text("\(viewModel.rules.count) rules")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(Color(nsColor: .controlBackgroundColor))
            .contextMenu {
                if viewModel.sourcesPath != nil {
                    Button("Change Sources Directory") {
                        showingSourcesPicker = true
                    }
                    
                    Divider()
                    
                    Button("Remove Sources Directory", role: .destructive) {
                        Task {
                            await viewModel.removeSourcesPath()
                        }
                    }
                }
            }
            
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
        .sheet(isPresented: $showingSourcesPicker) {
            SourcesPickerSheet(
                isPresented: $showingSourcesPicker,
                currentPath: viewModel.sourcesPath,
                onSelect: { path in
                    Task {
                        await viewModel.setSourcesPath(path)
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

