import SwiftUI

struct SidebarView: View {
    @Bindable var viewModel: MainViewModel
    @State private var showingAddProject = false
    @State private var showingSourcesPicker = false
    @State private var showingRemoveSourceConfirmation = false
    @State private var newProjectName = ""
    @State private var newProjectPath = ""
    
    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            HStack {
                Text("Rules Manager")
                    .font(.headline)
                    .padding(.vertical, 4)
                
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
                .pointingHandCursor()
                
                Button {
                    showingAddProject = true
                } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(.borderless)
                .help("Add Project")
                .pointingHandCursor()
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial)          
            
            // Sources Path Section
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Rules Source")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Spacer()
                    
                    if viewModel.sourcesPath != nil {
                        Button {
                            showingRemoveSourceConfirmation = true
                        } label: {
                            Image(systemName: "xmark.circle")
                        }
                        .buttonStyle(.borderless)
                        .help("Remove Sources Directory")
                        .pointingHandCursor()
                        
                        Button {
                            if let path = viewModel.sourcesPath {
                                NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: path)
                            }
                        } label: {
                            Image(systemName: "arrow.up.forward.app")
                        }
                        .buttonStyle(.borderless)
                        .help("Reveal in Finder")
                        .pointingHandCursor()
                    }
                    
                    Button {
                        showingSourcesPicker = true
                    } label: {
                        Image(systemName: viewModel.sourcesPath == nil ? "folder.badge.plus" : "folder.badge.gearshape")
                    }
                    .buttonStyle(.borderless)
                    .help(viewModel.sourcesPath == nil ? "Set Sources Directory" : "Change Sources Directory")
                    .pointingHandCursor()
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
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
            )
            .cornerRadius(8)
            .padding(4)
            .contextMenu {
                if viewModel.sourcesPath != nil {
                    Button("Reveal in Finder") {
                        if let path = viewModel.sourcesPath {
                            NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: path)
                        }
                    }
                    
                    Button("Change Sources Directory") {
                        showingSourcesPicker = true
                    }
                    
                    Divider()
                    
                    Button("Remove Sources Directory", role: .destructive) {
                        showingRemoveSourceConfirmation = true
                    }
                }
            }      
            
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
        .confirmationDialog(
            "Remove Rules Source?",
            isPresented: $showingRemoveSourceConfirmation,
            presenting: viewModel.sourcesPath
        ) { sourcesPath in
            Button("Remove", role: .destructive) {
                Task {
                    await viewModel.removeSourcesPath()
                }
            }
            Button("Cancel", role: .cancel) { }
        } message: { sourcesPath in
            Text("This will remove '\(sourcesPath)' as your rules source. The folder and files won't be deleted.")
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
        .pointingHandCursor()
    }
}

#Preview {
    let fileSystemService = FileSystemService()
    let rulesService = RulesService(
        fileSystemService: fileSystemService
    )
    let vm = MainViewModel(
        rulesService: rulesService,
        projectService: ProjectService(),
        applicationService: ApplicationService(),
        persistenceService: PersistenceService(),
        fileSystemService: fileSystemService
    )
    
    SidebarView(viewModel: vm)
}

