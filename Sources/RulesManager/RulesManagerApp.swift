import SwiftUI

@main
struct RulesManagerApp: App {
    @State private var viewModel: MainViewModel
    
    init() {
        // Determine sources path (default to ./sources in current directory)
        let sourcesPath = FileManager.default.currentDirectoryPath + "/sources"
        
        // Initialize services
        let fileSystemService = FileSystemService()
        let rulesService = RulesService(
            sourcesPath: sourcesPath,
            fileSystemService: fileSystemService
        )
        let projectService = ProjectService()
        let applicationService = ApplicationService()
        let persistenceService = PersistenceService()
        
        // Create ViewModel
        let vm = MainViewModel(
            rulesService: rulesService,
            projectService: projectService,
            applicationService: applicationService,
            persistenceService: persistenceService,
            fileSystemService: fileSystemService
        )
        
        _viewModel = State(initialValue: vm)
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .task {
                    await viewModel.loadData()
                }
                .frame(minWidth: 900, minHeight: 600)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}

