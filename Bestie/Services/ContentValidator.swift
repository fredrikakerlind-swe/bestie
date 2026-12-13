import Foundation

/// Kontrollerar att innehållet hänger ihop: unika id:n, att kategorier finns osv.
/// Används både av appen (varningsruta) och av enhetstesterna.
enum ContentValidator {
    static func validate(
        categories: [ScenarioCategory],
        scenarios: [Scenario],
        translations: [Translation],
        flagCards: [FlagCard],
        tips: [Tip],
        judgeTexts: JudgeTexts,
        personas: [ChatPersona] = []
    ) -> [String] {
        var problems: [String] = []

        // Id:n måste vara unika i hela appen, eftersom favoriter sparas per id.
        let allIDs = categories.map(\.id) + scenarios.map(\.id) + translations.map(\.id)
            + flagCards.map(\.id) + tips.map(\.id) + personas.map(\.id)
        var seen = Set<String>()
        for id in allIDs {
            if id.trimmingCharacters(in: .whitespaces).isEmpty {
                problems.append("En post saknar id.")
            } else if !seen.insert(id).inserted {
                problems.append("Id \"\(id)\" används mer än en gång.")
            }
        }

        let categoryIDs = Set(categories.map(\.id))
        for scenario in scenarios {
            if !categoryIDs.contains(scenario.category) {
                problems.append("Scenariot \"\(scenario.id)\" har kategorin \"\(scenario.category)\", som inte finns.")
            }
            if scenario.title.isBlank || scenario.meaning.isBlank || scenario.verdict.isBlank {
                problems.append("Scenariot \"\(scenario.id)\" har ett tomt fält.")
            }
            if !(1...3).contains(scenario.doThis.count) {
                problems.append("Scenariot \"\(scenario.id)\" ska ha 1 till 3 punkter i \"gor_sa_har\".")
            }
            if scenario.dontDo.isEmpty {
                problems.append("Scenariot \"\(scenario.id)\" ska ha minst en punkt i \"gor_inte_sa_har\".")
            }
            if let serious = scenario.serious, serious.text.isBlank {
                problems.append("Scenariot \"\(scenario.id)\" har en tom allvarstext.")
            }
        }

        for translation in translations where translation.phrase.isBlank || translation.meaning.isBlank {
            problems.append("Översättningen \"\(translation.id)\" har ett tomt fält.")
        }
        for card in flagCards where card.behavior.isBlank || card.explanation.isBlank {
            problems.append("Flaggkortet \"\(card.id)\" har ett tomt fält.")
        }
        for tip in tips where tip.text.isBlank {
            problems.append("Rådet \"\(tip.id)\" är tomt.")
        }

        for persona in personas where persona.name.isBlank || persona.description.isBlank || persona.opening.isBlank {
            problems.append("Killen \"\(persona.id)\" i personas.json har ett tomt fält.")
        }

        let rules = judgeTexts.rules
        let lists: [(String, [String])] = [
            ("anklagande", rules.accusing), ("sent", rules.lateNight),
            ("for_langt", rules.tooLong), ("for_mycket_tecken", rules.tooManyMarks),
            ("uppmuntrande", judgeTexts.encouraging),
        ]
        for (name, texts) in lists where texts.isEmpty {
            problems.append("judge.json: listan \"\(name)\" är tom.")
        }

        return problems
    }
}

extension String {
    var isBlank: Bool { trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}
