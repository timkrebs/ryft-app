import SwiftUI

struct ProfileWeightPage: View {
    let editor: BodySettingsEditor
    @State private var weight = ""
    @Environment(\.locale) private var locale

    private var weightKg: Double? { BodyWeight.parse(weight, locale: locale) }
    private var canSave: Bool {
        guard let weightKg, editor.servesBodyFields else { return false }
        return editor.isSavingWeight || (!editor.isBusy && (editor.weightSource != .manual || editor.weightKg != weightKg))
    }

    var body: some View {
        SubpageScaffold(Text("Weight")) {
            VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
                BodyWeightField(text: $weight)
                    .disabled(editor.isBusy)
                if let message = editor.bodyDetailsMessage {
                    BodyDetailsNotice(message: message)
                } else if editor.savedWeight {
                    GroupFooter(Text("Saved."))
                }
                if editor.weightSource == .manual {
                    GroupedCard {
                        GroupedRow.destructive(Text("Remove"), identifier: "profile.weight.remove") {
                            Task {
                                if await editor.setWeight(nil) { loadWeight() }
                            }
                        }
                    }
                    .disabled(editor.isBusy)
                }
            }
        }
        .pinnedBar {
            PillButton(Text("Save"), systemImage: PillButton.Icon.confirm, busy: editor.isSavingWeight) {
                guard let weightKg else { return }
                await editor.setWeight(weightKg)
            }
            .disabled(!canSave)
            .accessibilityIdentifier("profile.weight.save")
        }
        .task {
            editor.beginBodyDetails()
            loadWeight()
        }
        .onChange(of: editor.weightKg) { _, _ in
            if editor.savedWeight { loadWeight() }
        }
    }

    private func loadWeight() {
        weight = editor.weightKg.map { BodyWeight.number($0, locale: locale) } ?? ""
    }
}
