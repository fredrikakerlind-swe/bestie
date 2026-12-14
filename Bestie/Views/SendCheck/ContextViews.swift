import SwiftUI

/// Kompakt kort överst i "Ska jag skicka?": visar vad bästisen vet om läget.
struct ContextCard: View {
    @Environment(ContextStore.self) private var memory
    let edit: () -> Void

    var body: some View {
        Button(action: edit) {
            HStack(alignment: .top, spacing: 12) {
                Text("🧠")
                    .font(.title2)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Läget med honom")
                        .font(.subheadline.weight(.bold))
                    Text(memory.context.isEmpty
                         ? "Berätta läget så ger bästisen bättre råd."
                         : memory.context.summary)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Text(memory.context.isEmpty ? "Fyll i" : "Ändra")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
            .card(Theme.lavender)
        }
        .buttonStyle(.plain)
    }
}

/// Här fyller hon i läget. Inga namn, bara knappval och en valfri rad.
struct ContextEditorView: View {
    @Environment(ContextStore.self) private var memory
    @Environment(\.dismiss) private var dismiss
    @State private var draft = DatingContext()
    @State private var confirmForget = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Bästisen använder det här när du frågar henne på riktigt. Allt sparas bara på din telefon, och skickas bara med när du själv frågar.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                picker("Hur länge har ni pratat?", selection: $draft.talkingFor)
                picker("Vem skrev senast?", selection: $draft.lastWriter)
                picker("Har han svarat på ditt senaste?", selection: $draft.replyStatus)
                picker("Vem tar oftast initiativ?", selection: $draft.initiative)
                picker("Har ni setts IRL?", selection: $draft.metIRL)

                Section {
                    TextField("T.ex. \"han ställde in i fredags\"", text: $draft.note, axis: .vertical)
                        .lineLimit(2...4)
                } header: {
                    Text("Något mer bästisen borde veta?")
                } footer: {
                    Text("Skriv inga namn. Max \(DatingContext.maxNoteLength) tecken.")
                }

                Section {
                    Button("Glöm allt om honom", role: .destructive) {
                        confirmForget = true
                    }
                } footer: {
                    Text("Nollställer läget och bästisens minne av dina utkast. Bra när det är slut, eller när det är dags för någon ny. Minnet av utkast rensas annars automatiskt efter \(ContextStore.retentionDays) dagar.")
                }
            }
            .navigationTitle("Läget med honom")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Avbryt") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Spara") {
                        let edited = draft
                        memory.update { $0 = edited }
                        dismiss()
                    }
                    .bold()
                }
            }
            .confirmationDialog("Glömma allt om honom?", isPresented: $confirmForget, titleVisibility: .visible) {
                Button("Ja, glöm allt", role: .destructive) {
                    memory.forgetAll()
                    dismiss()
                }
            } message: {
                Text("Det går inte att ångra. Nytt kapitel!")
            }
        }
        .onAppear { draft = memory.context }
    }

    private func picker<Option: CaseIterable & Hashable & RawRepresentable>(
        _ title: String, selection: Binding<Option?>
    ) -> some View where Option.AllCases: RandomAccessCollection, Option: LabeledOption {
        Section(title) {
            Picker(title, selection: selection) {
                Text("Vet ej").tag(Option?.none)
                ForEach(Option.allCases, id: \.self) { option in
                    Text(option.label).tag(Option?.some(option))
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
    }
}

protocol LabeledOption {
    var label: String { get }
}

extension DatingContext.TalkingFor: LabeledOption {}
extension DatingContext.LastWriter: LabeledOption {}
extension DatingContext.ReplyStatus: LabeledOption {}
extension DatingContext.Initiative: LabeledOption {}
extension DatingContext.MetIRL: LabeledOption {}
