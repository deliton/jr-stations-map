import Foundation

enum PhotoDownload {
    static let userAgent = "JRStationsMap/1.0 (https://github.com/deliton/jr-stations-map)"

    static func request(for url: URL) -> URLRequest {
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        return request
    }

    static func check(_ response: URLResponse) throws {
        let status = (response as? HTTPURLResponse)?.statusCode ?? 200
        guard (200..<300).contains(status) else { throw PhotoStoreError.badResponse(status) }
    }

    @Sendable static func fetch(_ url: URL) async throws -> Data {
        let (data, response) = try await URLSession.shared.data(for: request(for: url))
        try check(response)
        return data
    }

    static func liveStore() -> PhotoStore {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        return PhotoStore(directory: caches.appendingPathComponent("Photos"), fetch: fetch)
    }
}
