import Foundation
import Observation

/// Allt innehåll i appen, inläst en gång vid start.
@Observable
final class ContentStore {
    private(set) var categories: [ScenarioCategory] = []
    private(set) var scenarios: [Scenario] = []
    private(set) var translations: [Translation] = []
    private(set) var flagCards: [FlagCard] = []
    private(set) var tips: [Tip] = []
    private(set) var personas: [ChatPersona] = []
    private(set) var judgeTexts = JudgeTexts(
        rules: .init(accusing: ["Nej."], lateNight: ["Sov på saken."], tooLong: ["Korta ner."], tooManyMarks: ["Lugn."]),
        encouraging: ["Skicka."]
    )

    /// Problem som hittats i innehållsfilerna. Visas som en varning i appen.
    private(set) var problems: [String] = []

    init(loader: ContentLoader = ContentLoader()) {
        load(with: loader)
    }

    func load(with loader: ContentLoader) {
        var problems: [String] = []

        func attempt<T: Decodable>(_ type: T.Type, _ file: String) -> T? {
            do {
                return try loader.load(type, from: file)
            } catch {
                problems.append(error.localizedDescription)
                return nil
            }
        }

        if let file = attempt(ScenarioFile.self, "scenarios") {
            categories = file.categories
            scenarios = file.scenarios
        }
        if let file = attempt(TranslationFile.self, "translations") {
            translations = file.translations
        }
        if let file = attempt(FlagFile.self, "flags") {
            flagCards = file.cards
        }
        if let file = attempt(TipFile.self, "tips") {
            tips = file.tips
        }
        if let texts = attempt(JudgeTexts.self, "judge") {
            judgeTexts = texts
        }
        if let file = attempt(PersonaFile.self, "personas") {
            personas = file.personas
        }

        problems += ContentValidator.validate(
            categories: categories,
            scenarios: scenarios,
            translations: translations,
            flagCards: flagCards,
            tips: tips,
            judgeTexts: judgeTexts,
            personas: personas
        )
        self.problems = problems
    }

    // MARK: - Uppslag

    func scenarios(in category: ScenarioCategory) -> [Scenario] {
        scenarios.filter { $0.category == category.id }
    }

    func scenario(id: String) -> Scenario? { scenarios.first { $0.id == id } }
    func translation(id: String) -> Translation? { translations.first { $0.id == id } }
    func tip(id: String) -> Tip? { tips.first { $0.id == id } }
}
