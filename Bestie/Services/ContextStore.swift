import Foundation
import Observation

/// Bästisens minne: "Läget med honom" och en logg över utkast (bara tid och dom, aldrig text).
/// Allt sparas lokalt på telefonen. Loggen rensas automatiskt efter 14 dagar.
@Observable
final class ContextStore {
    static let contextKey = "lagetMedHonom"
    static let logKey = "utkastlogg"
    static let retentionDays = 14

    private(set) var context: DatingContext
    private(set) var log: [DraftLogEntry]
    private let defaults: UserDefaults
    private let calendar: Calendar

    init(defaults: UserDefaults = .standard, calendar: Calendar = .current, now: Date = .now) {
        self.defaults = defaults
        self.calendar = calendar
        let decoder = JSONDecoder()
        context = defaults.data(forKey: Self.contextKey).flatMap { try? decoder.decode(DatingContext.self, from: $0) } ?? DatingContext()
        log = defaults.data(forKey: Self.logKey).flatMap { try? decoder.decode([DraftLogEntry].self, from: $0) } ?? []
        prune(now: now)
    }

    // MARK: - Läget

    func update(_ change: (inout DatingContext) -> Void, now: Date = .now) {
        var updated = context
        change(&updated)
        updated.note = String(updated.note.prefix(DatingContext.maxNoteLength))
        updated.updatedAt = now
        context = updated
        save()
    }

    /// "Han har svarat nu!"
    func heReplied(now: Date = .now) {
        update({
            $0.lastWriter = .him
            $0.replyStatus = .yes
        }, now: now)
    }

    /// "Glöm allt om honom": nollställer läget och loggen.
    func forgetAll() {
        context = DatingContext()
        log = []
        defaults.removeObject(forKey: Self.contextKey)
        defaults.removeObject(forKey: Self.logKey)
    }

    // MARK: - Loggen

    @discardableResult
    func logDraft(rule: MessageJudge.Rule, at date: Date = .now) -> UUID {
        prune(now: date)
        let entry = DraftLogEntry(date: date, localRule: String(describing: rule))
        log.append(entry)
        save()
        return entry.id
    }

    func setAITone(_ tone: DraftReview.Tone, for id: UUID) {
        guard let index = log.firstIndex(where: { $0.id == id }) else { return }
        log[index].aiTone = tone
        save()
    }

    /// Mönstret inför en ny fråga. Utkastet som just loggats (`excluding`) räknas inte som "förra".
    func pattern(now: Date = .now, excluding current: UUID? = nil) -> DraftPattern? {
        let entries = log.filter { $0.id != current && $0.date <= now }
        guard !entries.isEmpty else { return nil }
        let dayAgo = now.addingTimeInterval(-24 * 3600)
        let weekAgo = now.addingTimeInterval(-7 * 24 * 3600)
        let week = entries.filter { $0.date >= weekAgo }
        let previous = entries.map(\.date).max()
        return DraftPattern(
            last24h: entries.filter { $0.date >= dayAgo }.count,
            last7d: week.count,
            lateNight7d: week.filter { MessageJudge.lateNightHours.contains(calendar.component(.hour, from: $0.date)) }.count,
            dontSend7d: week.filter { $0.aiTone == .dontSend }.count,
            adjust7d: week.filter { $0.aiTone == .adjust }.count,
            send7d: week.filter { $0.aiTone == .send }.count,
            hoursSincePrevious: previous.map { Int(now.timeIntervalSince($0) / 3600) }
        )
    }

    func prune(now: Date = .now) {
        let cutoff = now.addingTimeInterval(-Double(Self.retentionDays) * 24 * 3600)
        let kept = log.filter { $0.date >= cutoff }
        if kept.count != log.count {
            log = kept
            save()
        }
    }

    private func save() {
        let encoder = JSONEncoder()
        defaults.set(try? encoder.encode(context), forKey: Self.contextKey)
        defaults.set(try? encoder.encode(log), forKey: Self.logKey)
    }
}
