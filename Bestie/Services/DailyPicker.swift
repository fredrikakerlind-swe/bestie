import Foundation

/// Väljer "dagens" post: samma hela dagen, ny vid midnatt.
enum DailyPicker {
    static func pick<T>(from items: [T], on date: Date = .now, calendar: Calendar = .current) -> T? {
        guard !items.isEmpty else { return nil }
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        return items[day % items.count]
    }
}
