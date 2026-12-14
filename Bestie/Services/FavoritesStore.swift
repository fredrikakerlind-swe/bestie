import Foundation
import Observation

/// Stjärnmärkta scenarier, översättningar och råd. Sparas lokalt på telefonen som en lista med id:n.
@Observable
final class FavoritesStore {
    static let storageKey = "favoriter"

    private(set) var ids: Set<String>
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.storageKey),
           let stored = try? JSONDecoder().decode([String].self, from: data) {
            ids = Set(stored)
        } else {
            ids = []
        }
    }

    func contains(_ id: String) -> Bool { ids.contains(id) }

    func toggle(_ id: String) {
        if ids.contains(id) {
            ids.remove(id)
        } else {
            ids.insert(id)
        }
        save()
    }

    func removeAll() {
        ids = []
        defaults.removeObject(forKey: Self.storageKey)
    }

    private func save() {
        let data = try? JSONEncoder().encode(ids.sorted())
        defaults.set(data, forKey: Self.storageKey)
    }
}
