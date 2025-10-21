import SwiftUI

struct AddProjectSheet: View {
    @Binding var isPresented: Bool
    let onAdd: (String, String) -> Void
    
    @State private var projectName = ""
    @State private var projectPath = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Project Details") {
                    TextField("Name", text: $projectName)
                    
                    HStack {
                        TextField("Path", text: $projectPath)
                        Button("Browse...") {
                            selectFolder()
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Add Project")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        onAdd(projectName, projectPath)
                        isPresented = false
                    }
                    .disabled(projectName.isEmpty || projectPath.isEmpty)
                }
            }
        }
        .frame(width: 450, height: 250)
    }
    
    private func selectFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false
        
        if panel.runModal() == .OK, let url = panel.url {
            projectPath = url.path
            if projectName.isEmpty {
                projectName = url.lastPathComponent
            }
        }
    }
}

#Preview {
    AddProjectSheet(
        isPresented: .constant(true),
        onAdd: { name, path in
            print("Add: \(name) at \(path)")
        }
    )
}

