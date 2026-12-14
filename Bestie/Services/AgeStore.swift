import Foundation
import Observation

/// Håller användarens åldersgrupp. Sparas lokalt som en kod ("15-17"), aldrig som födelseår.
@Observable
final class AgeStore {
    static let storageKey = "aldersgrupp"

    private(set) var group: AgeGroup?
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        group = defaults.string(forKey: Self.storageKey).flatMap(AgeGroup.init(rawValue:))
    }

    /// Sätts en gång vid första start. Ändras bara genom att återställa appen.
    func set(_ group: AgeGroup) {
        self.group = group
        defaults.set(group.rawValue, forKey: Self.storageKey)
    }

    func reset() {
        group = nil
        defaults.removeObject(forKey: Self.storageKey)
    }
}
