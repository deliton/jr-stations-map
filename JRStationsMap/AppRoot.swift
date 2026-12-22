import SwiftUI

struct AppRoot: View {
    let options: LaunchOptions

    init(arguments: [String]) {
        options = LaunchOptions(arguments: arguments)
    }

    var body: some View {
        Group {
            if options.showsPlaybook {
                ComponentCatalog()
            } else {
                RootView(model: .live(options: options))
            }
        }
        .environment(\.locale, AppLanguage.locale())
    }
}
