import Foundation

enum Loadable<Value> {
    case loading
    case loaded(Value)
    case missing
    case failed

    var value: Value? {
        if case .loaded(let value) = self { value } else { nil }
    }
}

extension Loadable: Equatable where Value: Equatable {}
extension Loadable: Sendable where Value: Sendable {
    static func from(_ load: @Sendable () async throws -> Value?) async -> Loadable<Value> {
        do {
            guard let value = try await load() else { return .missing }
            return .loaded(value)
        } catch {
            return .failed
        }
    }
}
