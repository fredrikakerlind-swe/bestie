import SwiftUI

/// Första skärmen: åldersgrupp. Bara gruppen sparas, aldrig födelseåret.
struct AgeGateView: View {
    @Environment(AgeStore.self) private var age
    @State private var birthYear: Int?
    @State private var confirm = false

    private let currentYear = Calendar.current.component(.year, from: .now)
    private var years: [Int] { Array((currentYear - 100)...(currentYear - 5)).reversed() }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Hej bästis 👋")
                    .font(.largeTitle.bold())
                Text("Innan vi börjar: hur gammal är du? Appen anpassar innehållet och AI-delarna efter din ålder.")
                    .font(.title3)
                    .fixedSize(horizontal: false, vertical: true)

                if #available(iOS 26.0, *) {
                    AppleAgeRangeButton { group in
                        age.set(group)
                    }
                    Text("eller")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Vilket år är du född?")
                        .font(.headline)
                    Picker("Födelseår", selection: $birthYear) {
                        Text("Välj år").tag(Int?.none)
                        ForEach(years, id: \.self) { year in
                            Text(String(year)).tag(Int?.some(year))
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 150)
                }
                .card()

                Button {
                    confirm = true
                } label: {
                    Text("Fortsätt")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                .disabled(birthYear == nil)

                Label("Vi sparar bara din åldersgrupp (till exempel 15–17) på telefonen, aldrig året. Ingen inloggning, inget konto.", systemImage: "lock.fill")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
        }
        .background(Theme.background)
        .alert(birthYear.map { "Född \($0)?" } ?? "Födelseår", isPresented: $confirm) {
            Button("Ja, det stämmer") {
                if let birthYear {
                    age.set(AgeGroup.from(birthYear: birthYear))
                }
            }
            Button("Ändra", role: .cancel) {}
        } message: {
            Text("Åldern går bara att ändra genom att återställa appen, och då raderas allt den sparat.")
        }
    }
}

/// Visas för den som är under 13. Ingen AI, inget innehåll om dejting.
struct Under13View: View {
    @Environment(AgeStore.self) private var age
    @Environment(FavoritesStore.self) private var favorites
    @Environment(ContextStore.self) private var memory
    @State private var confirmReset = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Hej! 💜")
                    .font(.largeTitle.bold())
                Text("Den här appen är gjord för dig som är 13 år eller äldre. Kom tillbaka när du har fyllt 13!")
                    .font(.title3)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Vill du prata med någon om något? BRIS finns för alla under 18. Det är gratis, och du behöver inte säga vem du är.")
                        .fixedSize(horizontal: false, vertical: true)
                    SupportContactsView(topics: [.youth, .emergency])
                }
                .card(Theme.calm)

                Button("Valde du fel år? Börja om") {
                    confirmReset = true
                }
                .font(.footnote)
            }
            .padding(24)
        }
        .background(Theme.background)
        .confirmationDialog("Börja om?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Börja om", role: .destructive) {
                AppReset.resetAll(age: age, favorites: favorites, memory: memory)
            }
        }
    }
}
