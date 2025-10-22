import Testing
import Foundation
@testable import RulesManager

@Suite("DirectoryNode Model Tests")
struct DirectoryNodeTests {
    @Test("DirectoryNode conforms to Sendable")
    func testDirectoryNodeSendable() {
        let node = DirectoryNode(
            id: UUID(),
            path: "/test",
            name: "test",
            children: [],
            isDirectory: true,
            appliedRules: []
        )
        Task {
            let _ = node  // Should compile without warnings
        }
    }
    
    @Test("DirectoryNode recursive children structure")
    func testRecursiveChildren() {
        let child1 = DirectoryNode(
            id: UUID(),
            path: "/test/child1",
            name: "child1",
            children: [],
            isDirectory: true,
            appliedRules: []
        )
        let child2 = DirectoryNode(
            id: UUID(),
            path: "/test/child2",
            name: "child2",
            children: [],
            isDirectory: false,
            appliedRules: []
        )
        let parent = DirectoryNode(
            id: UUID(),
            path: "/test",
            name: "test",
            children: [child1, child2],
            isDirectory: true,
            appliedRules: []
        )
        
        #expect(parent.children.count == 2)
        #expect(parent.children[0].name == "child1")
        #expect(parent.children[0].isDirectory == true)
        #expect(parent.children[1].name == "child2")
        #expect(parent.children[1].isDirectory == false)
    }
    
    @Test("DirectoryNode equality based on id")
    func testDirectoryNodeEquality() {
        let id = UUID()
        let node1 = DirectoryNode(
            id: id,
            path: "/test1",
            name: "test1",
            children: [],
            isDirectory: true,
            appliedRules: []
        )
        let node2 = DirectoryNode(
            id: id,
            path: "/test2",
            name: "test2",
            children: [],
            isDirectory: false,
            appliedRules: []
        )
        #expect(node1 == node2)
    }
    
    @Test("DirectoryNode hashable")
    func testDirectoryNodeHashable() {
        let id = UUID()
        let node1 = DirectoryNode(
            id: id,
            path: "/test1",
            name: "test1",
            children: [],
            isDirectory: true,
            appliedRules: []
        )
        let node2 = DirectoryNode(
            id: id,
            path: "/test2",
            name: "test2",
            children: [],
            isDirectory: false,
            appliedRules: []
        )
        
        var set = Set<DirectoryNode>()
        set.insert(node1)
        set.insert(node2)
        
        #expect(set.count == 1)
    }
    
    @Test("Find node by path")
    func testFindNodeByPath() {
        let child1 = DirectoryNode(
            id: UUID(),
            path: "/test/child1",
            name: "child1",
            children: [],
            isDirectory: true,
            appliedRules: []
        )
        let child2 = DirectoryNode(
            id: UUID(),
            path: "/test/child2",
            name: "child2",
            children: [],
            isDirectory: false,
            appliedRules: []
        )
        let parent = DirectoryNode(
            id: UUID(),
            path: "/test",
            name: "test",
            children: [child1, child2],
            isDirectory: true,
            appliedRules: []
        )
        
        let found = parent.find(path: "/test/child1")
        #expect(found != nil)
        #expect(found?.name == "child1")
        
        let notFound = parent.find(path: "/test/nonexistent")
        #expect(notFound == nil)
    }
}

