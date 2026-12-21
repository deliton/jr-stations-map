import Foundation

struct AppSettings {
    static let locationChosenKey = "onboarding.locationChosen"

    let defaults: UserDefaults

    var hasChosenLocation: Bool {
        get { defaults.bool(forKey: Self.locationChosenKey) }
        nonmutating set { defaults.set(newValue, forKey: Self.locationChosenKey) }
    }
}
