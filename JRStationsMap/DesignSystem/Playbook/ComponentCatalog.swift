import Prefire
import SwiftUI

struct ComponentCatalog: View {
    var body: some View {
        NavigationStack {
            PlaybookView(isComponent: true, previewModels: PreviewModels.models)
        }
    }
}
