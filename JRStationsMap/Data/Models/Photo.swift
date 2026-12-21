import Foundation

struct Photo: Identifiable, Hashable, Sendable {
    let id: String
    let caption: LocalizedText?
    let url: URL
    let largeURL: URL?
    let width: Int
    let height: Int
    let author: String
    let license: String
    let sourceURL: URL?

    var aspectRatio: Double {
        height > 0 ? Double(width) / Double(height) : 1
    }
}
