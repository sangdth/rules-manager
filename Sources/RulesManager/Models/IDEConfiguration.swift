import Foundation

/// Configuration for IDE-specific rules storage
struct IDEConfiguration: Codable, Hashable, Sendable {
    let name: String           // e.g., "Cursor", "VSCode"
    let rulesFolder: String    // e.g., ".cursor/rules"
    let fileExtension: String  // e.g., ".mdc"
    
    /// Default Cursor IDE configuration
    static let cursor = IDEConfiguration(
        name: "Cursor",
        rulesFolder: ".cursor/rules",
        fileExtension: ".mdc"
    )
    
    /// VSCode configuration (for future use)
    static let vscode = IDEConfiguration(
        name: "VSCode",
        rulesFolder: ".vscode/rules",
        fileExtension: ".md"
    )
}

