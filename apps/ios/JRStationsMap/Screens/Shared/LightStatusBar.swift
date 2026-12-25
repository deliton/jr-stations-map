import SwiftUI
import UIKit

struct LightStatusBar: UIViewRepresentable {
    func makeUIView(context: Context) -> LightStatusBarAnchor {
        LightStatusBarAnchor()
    }

    func updateUIView(_ anchor: LightStatusBarAnchor, context: Context) {}

    static func dismantleUIView(_ anchor: LightStatusBarAnchor, coordinator: ()) {
        anchor.release()
    }
}

final class LightStatusBarAnchor: UIView {
    private(set) var cover: UIWindow?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        release()
        if let scene = window?.windowScene {
            cover = Self.cover(over: scene)
        }
    }

    func release() {
        cover?.isHidden = true
        cover = nil
    }

    static func cover(over scene: UIWindowScene) -> UIWindow {
        let cover = UIWindow(windowScene: scene)
        cover.windowLevel = .normal + 1
        cover.backgroundColor = .clear
        cover.isUserInteractionEnabled = false
        cover.accessibilityElementsHidden = true
        cover.rootViewController = LightStatusBarController()
        cover.isHidden = false
        return cover
    }
}

final class LightStatusBarController: UIViewController {
    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }
}
