import SwiftUI

enum LocationNotice: Equatable {
    case off
    case far
    case unknown

    var title: LocalizedStringKey {
        switch self {
        case .off: "位置情報がオフになっています"
        case .far: "近くにJRの駅がありません"
        case .unknown: "現在地を取得できませんでした"
        }
    }

    var message: LocalizedStringKey {
        switch self {
        case .off: "設定で位置情報を許可すると、いちばん近いJRの駅を表示します。"
        case .far: "いちばん近いJRの駅まで150 km以上あります。駅名で検索するか、地図から探してください。"
        case .unknown: "しばらくしてからもう一度お試しください。"
        }
    }
}

extension LocationNotice? {
    var isShown: Bool {
        get { self != nil }
        set { self = newValue ? self : nil }
    }
}

struct LocationAlert: ViewModifier {
    @Binding var notice: LocationNotice?
    let openURL: OpenURLAction

    func body(content: Content) -> some View {
        content.alert(notice?.title ?? "", isPresented: $notice.isShown, presenting: notice) { shown in
            if shown == .off {
                Button("設定を開く", action: openSettings)
            }
            Button("閉じる", role: .cancel, action: dismiss)
        } message: { shown in
            Text(shown.message)
        }
    }

    func dismiss() {
        notice = nil
    }

    func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }
}
