import SwiftUI

struct JSONStateView: View {
    @Bindable var viewModel: MainViewModel
    
    private var stateJSON: String {
        // Build encodable state dictionary
        var state: [String: Any] = [:]
        
        // Projects (already Codable)
        state["projects"] = viewModel.projects.map { project in
            [
                "id": project.id.uuidString,
                "name": project.name,
                "path": project.path,
                "addedDate": ISO8601DateFormatter().string(from: project.addedDate),
                "ideConfig": [
                    "name": project.ideConfig.name,
                    "rulesFolder": project.ideConfig.rulesFolder
                ]
            ]
        }
        
        // Rules (already Codable)
        state["rules"] = viewModel.rules.map { rule in
            [
                "id": rule.id.uuidString,
                "name": rule.name,
                "path": rule.path,
                "contentHash": rule.contentHash,
                "lastModified": ISO8601DateFormatter().string(from: rule.lastModified)
            ]
        }
        
        // Selected Project
        if let selectedProject = viewModel.selectedProject {
            state["selectedProject"] = [
                "id": selectedProject.id.uuidString,
                "name": selectedProject.name,
                "path": selectedProject.path,
                "addedDate": ISO8601DateFormatter().string(from: selectedProject.addedDate),
                "ideConfig": [
                    "name": selectedProject.ideConfig.name,
                    "rulesFolder": selectedProject.ideConfig.rulesFolder
                ]
            ]
        } else {
            state["selectedProject"] = NSNull()
        }
        
        // Selected Directory
        if let selectedDirectory = viewModel.selectedDirectory {
            state["selectedDirectory"] = directoryNodeToDict(selectedDirectory)
        } else {
            state["selectedDirectory"] = NSNull()
        }
        
        // Detected Applied Rules for selected directory
        if let selectedDirectory = viewModel.selectedDirectory {
            let detectedRules = selectedDirectory.detectedRules
            state["detectedAppliedRules"] = detectedRules.map { rule in
                detectedRuleToDict(rule)
            }
        } else {
            state["detectedAppliedRules"] = []
        }
        
        // Encode to JSON
        do {
            let jsonData = try JSONSerialization.data(
                withJSONObject: state,
                options: [.prettyPrinted, .sortedKeys]
            )
            return String(data: jsonData, encoding: .utf8) ?? "Error: Failed to convert JSON to string"
        } catch {
            return "Error encoding state: \(error.localizedDescription)"
        }
    }
    
    private func directoryNodeToDict(_ node: DirectoryNode) -> [String: Any] {
        [
            "id": node.id.uuidString,
            "path": node.path,
            "name": node.name,
            "isDirectory": node.isDirectory,
            "childrenCount": node.children.count,
            "detectedRulesCount": node.detectedRules.count
        ]
    }
    
    private func detectedRuleToDict(_ rule: DetectedAppliedRule) -> [String: Any] {
        var dict: [String: Any] = [
            "id": rule.id.uuidString,
            "fileName": rule.fileName,
            "directoryPath": rule.directoryPath
        ]
        
        // Handle status enum
        switch rule.status {
        case .appliedByUs(let app):
            dict["status"] = "appliedByUs"
            dict["application"] = [
                "id": app.id.uuidString,
                "appliedDate": ISO8601DateFormatter().string(from: app.appliedDate),
                "appliedHash": app.appliedHash
            ]
        case .manuallyAdded:
            dict["status"] = "manuallyAdded"
        case .missing:
            dict["status"] = "missing"
        }
        
        if let fileHash = rule.fileHash {
            dict["fileHash"] = fileHash
        } else {
            dict["fileHash"] = NSNull()
        }
        
        return dict
    }
    
    var body: some View {
        ScrollView {
            Text(stateJSON)
                .font(.system(.body, design: .monospaced))
                .textSelection(.enabled)
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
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
    
    JSONStateView(viewModel: vm)
}

