import Testing
import Foundation
@testable import RulesManager

@Suite("RulesManagerError Tests")
struct RulesManagerErrorTests {
    @Test("RulesManagerError conforms to LocalizedError")
    func testLocalizedError() {
        let error = RulesManagerError.projectNotFound
        let description = error.errorDescription
        #expect(description != nil)
        #expect(description?.isEmpty == false)
    }
    
    @Test("All error cases have descriptions")
    func testAllErrorDescriptions() {
        let errors: [RulesManagerError] = [
            .projectNotFound,
            .ruleNotFound,
            .invalidPath,
            .fileSystemError(NSError(domain: "test", code: 1)),
            .persistenceError(NSError(domain: "test", code: 2)),
            .hashCalculationFailed,
            .applicationNotFound,
            .duplicateApplication
        ]
        
        for error in errors {
            let description = error.errorDescription
            #expect(description != nil)
            #expect(description?.isEmpty == false)
        }
    }
    
    @Test("Error descriptions are user-friendly")
    func testUserFriendlyDescriptions() {
        let projectError = RulesManagerError.projectNotFound
        #expect(projectError.errorDescription?.contains("project") == true)
        
        let ruleError = RulesManagerError.ruleNotFound
        #expect(ruleError.errorDescription?.contains("rule") == true)
        
        let pathError = RulesManagerError.invalidPath
        #expect(pathError.errorDescription?.contains("path") == true)
    }
}

