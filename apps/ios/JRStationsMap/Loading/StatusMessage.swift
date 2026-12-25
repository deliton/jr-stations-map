import SwiftUI

struct StatusMessage: View {
    let icon: ImageResource
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    var retry: (() -> Void)?

    var body: some View {
        VStack(spacing: Space.pt12) {
            JRIcon(resource: icon, size: Size.iconLG)
                .foregroundStyle(Color(.textSecondary))
                .frame(width: Size.tileLarge, height: Size.tileLarge)
                .background(Color(.surfaceSunken), in: Circle())
            Text(title)
                .jrTextStyle(.heading)
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
            Text(message)
                .jrTextStyle(.body)
                .foregroundStyle(Color(.textSecondary))
                .multilineTextAlignment(.center)
            if let retry {
                JRButton(title: "もう一度", kind: .small, action: retry)
                    .accessibilityIdentifier("status.retry")
            }
        }
        .padding(Space.pt24)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("status.message")
    }

    static func failed(retry: @escaping () -> Void) -> StatusMessage {
        StatusMessage(
            icon: .close, title: "読み込めませんでした", message: "駅のデータを開けませんでした。もう一度お試しください。", retry: retry
        )
    }

    static var unreadable: StatusMessage {
        StatusMessage(icon: .close, title: "読み込めませんでした", message: "駅のデータを開けませんでした。")
    }

    static var missing: StatusMessage {
        StatusMessage(icon: .search, title: "見つかりません", message: "このデータはまだありません。")
    }
}

struct LoadingView<Value: Sendable, Content: View, Placeholder: View>: View {
    let load: @Sendable () async throws -> Value?
    let isAnimated: Bool
    let content: (Value) -> Content
    let placeholder: () -> Placeholder
    @State private var state: Loadable<Value> = .loading
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        load: @escaping @Sendable () async throws -> Value?,
        isAnimated: Bool = true,
        @ViewBuilder content: @escaping (Value) -> Content,
        @ViewBuilder placeholder: @escaping () -> Placeholder
    ) {
        self.load = load
        self.isAnimated = isAnimated
        self.content = content
        self.placeholder = placeholder
    }

    var body: some View {
        ZStack {
            switch state {
            case .loading:
                placeholder().shimmering(isAnimated).transition(.opacity)
            case .loaded(let value):
                content(value).transition(.opacity)
            case .missing:
                StatusMessage.missing.transition(.settle)
            case .failed:
                StatusMessage.unreadable.transition(.settle)
            }
        }
        .task { await run() }
    }

    private func run() async {
        let next = await Loadable.from(load)
        withAnimation(Motion.respecting(reduceMotion, Motion.fade)) {
            state = next
        }
    }
}

#Preview("Status · Failed", traits: .sizeThatFitsLayout) {
    PreviewPair { StatusMessage.failed {} }
}

#Preview("Status · Missing", traits: .sizeThatFitsLayout) {
    PreviewPair { StatusMessage.missing }
}
