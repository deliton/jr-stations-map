import SwiftUI
import Testing
import UIKit

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct StatusBarProbeTests {
    private func note(_ name: String, _ window: UIWindow) async throws {
        try await Host.settle()
        let folder = HeaderReviewTests.folder
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let style = window.windowScene?.statusBarManager?.statusBarStyle.rawValue ?? -1
        try "STATUS \(name) \(style)\n".write(
            to: folder.appendingPathComponent("status-\(name).txt"), atomically: true, encoding: .utf8
        )
        window.isHidden = true
    }

    @Test func plain() async throws {
        try await note("plain", Host.show(Color.white))
    }

    @Test func controller() async throws {
        let window = try Host.show(Color.white)
        window.rootViewController = LightStatusBarController()
        try await note("controller", window)
    }

    @Test func toolbarHidden() async throws {
        let view = NavigationStack {
            Color.black.toolbar(.hidden, for: .navigationBar).toolbarColorScheme(.dark, for: .navigationBar)
        }
        try await note("toolbar-hidden", Host.show(view))
    }

    @Test func toolbarShown() async throws {
        let view = NavigationStack {
            Color.black.navigationTitle(Text(verbatim: "T")).navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(.hidden, for: .navigationBar).toolbarColorScheme(.dark, for: .navigationBar)
        }
        try await note("toolbar-shown", Host.show(view))
    }

    @Test func toolbarFilled() async throws {
        let view = NavigationStack {
            Color.black.navigationTitle(Text(verbatim: "T")).navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(.visible, for: .navigationBar).toolbarColorScheme(.dark, for: .navigationBar)
        }
        try await note("toolbar-filled", Host.show(view))
    }

    @Test func cover() async throws {
        try await note("cover", Host.show(Color.black.background { LightStatusBar() }))
    }
}
