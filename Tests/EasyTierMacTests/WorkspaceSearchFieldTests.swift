import AppKit
import SwiftUI
import Testing
@testable import EasyTierMac

@MainActor
@Test(arguments: ["", "web"])
func searchFieldsMatchTheInitialNodeFieldHeight(query: String) {
    let node = TextField("tcp://host:11010", text: .constant(""))
        .textFieldStyle(FrostedFieldStyle())
    let sidebar = WorkspaceSearchField(
        text: .constant(query),
        prompt: "Search everything",
        focusShortcut: KeyboardShortcut("f")
    )
    let services = WorkspaceSearchField(
        text: .constant(query),
        prompt: "Search services",
        resultCount: 1,
        totalCount: 3
    )
    let height = NSHostingView(rootView: node.frame(width: 240)).fittingSize.height

    #expect(height > 0)
    #expect(NSHostingView(rootView: sidebar.frame(width: 240)).fittingSize.height == height)
    #expect(NSHostingView(rootView: services.frame(width: 500)).fittingSize.height == height)
}
