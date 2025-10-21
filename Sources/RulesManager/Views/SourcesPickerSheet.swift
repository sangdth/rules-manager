import SwiftUI

struct SourcesPickerSheet: View {
    @Binding var isPresented: Bool
    let currentPath: String?
    let onSelect: (String) -> Void
    
    @State private var selectedPath: String = ""
    @State private var errorMessage: String?
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Select Rules Source Directory")
                .font(.headline)
            
            if let current = currentPath {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Current:")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(current)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(8)
            }
            
            HStack {
                TextField("Directory Path", text: $selectedPath)
                    .textFieldStyle(.roundedBorder)
                
                Button("Browse...") {
                    selectDirectory()
                }
            }
            
            if let errorMessage = errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
            
            HStack {
                Button("Cancel") {
                    isPresented = false
                }
                .keyboardShortcut(.cancelAction)
                
                Spacer()
                
                Button("Set Source") {
                    if validatePath() {
                        onSelect(selectedPath)
                        isPresented = false
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(selectedPath.isEmpty)
            }
        }
        .padding()
        .frame(width: 500)
        .onAppear {
            if let current = currentPath {
                selectedPath = current
            }
        }
    }
    
    private func selectDirectory() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = "Select the directory containing your .mdc rule files"
        
        if !selectedPath.isEmpty {
            panel.directoryURL = URL(fileURLWithPath: selectedPath)
        }
        
        if panel.runModal() == .OK, let url = panel.url {
            selectedPath = url.path
            errorMessage = nil
        }
    }
    
    private func validatePath() -> Bool {
        if selectedPath.isEmpty {
            errorMessage = "Please select a directory"
            return false
        }
        
        var isDirectory: ObjCBool = false
        if !FileManager.default.fileExists(atPath: selectedPath, isDirectory: &isDirectory) {
            errorMessage = "Directory does not exist"
            return false
        }
        
        if !isDirectory.boolValue {
            errorMessage = "Path is not a directory"
            return false
        }
        
        errorMessage = nil
        return true
    }
}

#Preview {
    SourcesPickerSheet(
        isPresented: .constant(true),
        currentPath: "/Users/example/rules",
        onSelect: { _ in }
    )
}

