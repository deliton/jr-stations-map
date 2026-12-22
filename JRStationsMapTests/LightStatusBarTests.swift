import SwiftUI
import Testing
import UIKit

@testable import JRStationsMap

@MainActor
struct LightStatusBarTests {
    @Test func theCoverAsksForALightClockAndLetsTouchesThrough() throws {
        let window = try Host.show(Color.black)
        let scene = try #require(window.windowScene)
        let cover = LightStatusBarAnchor.cover(over: scene)
        #expect(cover.rootViewController?.preferredStatusBarStyle == .lightContent)
        #expect(!cover.isUserInteractionEnabled)
        #expect(cover.accessibilityElementsHidden)
        cover.isHidden = true
        window.isHidden = true
    }

    @Test func theCoverLivesOnlyWhileTheHeaderIsOnScreen() throws {
        let window = try Host.show(Color.black)
        let anchor = LightStatusBarAnchor()
        #expect(anchor.cover == nil)
        window.addSubview(anchor)
        #expect(anchor.cover?.isHidden == false)
        anchor.removeFromSuperview()
        #expect(anchor.cover == nil)
        window.isHidden = true
    }
}
