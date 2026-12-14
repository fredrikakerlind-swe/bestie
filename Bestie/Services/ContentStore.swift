import Foundation
import Observation

/// Allt innehåll i appen, inläst en gång vid start.
@Observable
final class ContentStore {
    private(set) var categories: [ScenarioCategory] = []
    private(set) var allScenarios: [Scenario] = []
    private(set) var allTranslations: [Translation] = []
    private(set) var allFlagCards: [FlagCard] = []
    private(set) var allTips: [Tip] = []
    private(set) var feelingBad = FeelingBadContent.fallback

    /// Åldersgruppen som innehållet filtreras för. Sätts av RootView.
    var ageGroup: AgeGroup = .adult

    /// Scenarier som väntar på expertgranskning syns i Xcode- och TestFlight-byggen, men inte i App Store.
    var showsUnreviewedContent = ReleaseChannel.showsUnreviewedContent

    var scenarios: [Scenario] {
        allScenarios.filter { isVisible($0.audience) && (showsUnreviewedContent || !$0.awaitsExpertReview) }
    }
    var translations: [Translation] { allTranslations.filter { isVisible($0.audience) } }
    var flagCards: [FlagCard] { allFlagCards.filter { isVisible($0.audience) } }
    var tips: [Tip] { allTips.filter { isVisible($0.audience) } }

    private func isVisible(_ audience: ContentAudience?) -> Bool {
        audience?.isVisible(for: ageGroup) ?? true
    }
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
            allScenarios = file.scenarios
        }
        if let file = attempt(TranslationFile.self, "translations") {
            allTranslations = file.translations
        }
        if let file = attempt(FlagFile.self, "flags") {
            allFlagCards = file.cards
        }
        if let file = attempt(TipFile.self, "tips") {
            allTips = file.tips
        }
        if let texts = attempt(JudgeTexts.self, "judge") {
            judgeTexts = texts
        }
        if let file = attempt(PersonaFile.self, "personas") {
            personas = file.personas
        }
        if let content = attempt(FeelingBadContent.self, "feelingbad") {
            feelingBad = content
        }

        problems += ContentValidator.validate(
            categories: categories,
            scenarios: allScenarios,
            translations: allTranslations,
            flagCards: allFlagCards,
            tips: allTips,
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

/// Var appen körs: Xcode, TestFlight eller App Store.
enum ReleaseChannel {
    static var showsUnreviewedContent: Bool {
        #if DEBUG
        return true
        #else
        // TestFlight-byggen har ett kvitto som heter "sandboxReceipt".
        return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        #endif
    }
}
