import SwiftUI

extension DirectionHydrationAdapter {
    func ownsSetup(_ id: UUID) -> Bool {
        current() && scan.presented == .setup(tagID: id, restoreRevision: nil) && !scan.store.isTombstoned(id)
    }

    struct Setup {
        let draft: Binding<NFCTagDraft>
        let volume, caffeine: Binding<String>
        let logNow: Binding<Bool>
        let editing, writing, saving: Bool
        let result: Result<Void, NFCTagWriteError>?
        let problem: String?
        let write, save: () -> Void
    }

    func setup(_ id: UUID, form: Setup) -> DirectionHydrationSetup {
        let draft = form.draft
        let copy = DirectionHydrationSetup.Copy(title: words("Set up sticker"), stickerID: words("Sticker ID"),
                                               name: words("Sticker name"), drink: words("Drink type"), volume: words("Custom volume (ml)"),
                                               mode: words("Logging mode"), instant: words("Instant"), ask: words("Ask (50 % or 100 %)"),
                                               include: words("Include caffeine"), caffeine: words("Caffeine (mg)"), logNow: words("Log a drink now"),
                                               hint: words("Hold your iPhone near the sticker."))
        let drinks = HydrationDrinkType.allCases.map { type in
            DirectionPromptAction(title: drink(type.rawValue), identifier: type.rawValue) { draft.drinkType.wrappedValue = type.rawValue }
        }
        let volume = Binding(get: { form.volume.wrappedValue }, set: { value in
            form.volume.wrappedValue = value
            draft.volumeMl.wrappedValue = Int(value.trimmingCharacters(in: .whitespacesAndNewlines))
        })
        let caffeine = Binding(get: { form.caffeine.wrappedValue }, set: { value in
            form.caffeine.wrappedValue = value
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            draft.caffeineMg.wrappedValue = Double(trimmed.replacingOccurrences(of: locale.decimalSeparator ?? ".", with: "."))
        })
        let ask = Binding(get: { draft.mode.wrappedValue == .askHalf }, set: { draft.mode.wrappedValue = $0 ? .askHalf : .instant })
        let feedback: String? = switch form.result {
        case .success: words("Sticker written.")
        case .failure(let error) where error != .cancelled: error.message
        default: nil
        }
        let enabled = ownsSetup(id) && scan.store.scanDataAllowed
        return DirectionHydrationSetup(copy: copy, stickerID: id.uuidString, name: draft.name, drinks: drinks,
                                       selectedDrink: draft.drinkType.wrappedValue, volume: volume, ask: ask,
                                       include: draft.hasCaffeine, caffeine: caffeine, logNow: form.logNow, editing: form.editing,
                                       feedback: feedback, problem: form.problem,
                                       write: .init(title: words("Write sticker"), identifier: "hydration.sticker.write",
                                                    enabled: enabled, busy: form.writing, perform: form.write),
                                       save: .init(title: words("Save"), identifier: "hydration.sticker.save",
                                                   enabled: enabled, busy: form.saving, perform: form.save)) {
            if ownsSetup(id) { scan.dismissPresentation() }
        }
    }

    func overwrite(_ contents: HydrationTagContents, confirm: @escaping () -> Void, cancel: @escaping () -> Void) -> DirectionConfirmPrompt {
        let message: String
        switch contents.kind {
        case .otherSticker(let id):
            if let name = scan.store.tag(id)?.name ?? scan.store.deletedTagSnapshot(id)?.name {
                message = words("This sticker is set up as “\(name)”.")
            } else {
                message = words("This sticker is set up for another drink.")
            }
        case .foreign:
            message = words("This sticker holds other content.")
        }
        return DirectionConfirmPrompt(title: words("Overwrite sticker?"), message: message,
                                      destructive: .init(title: words("Overwrite"), identifier: "hydration.overwrite", perform: confirm),
                                      cancelTitle: words("Cancel"), cancel: cancel, namespace: "hydration")
    }
}
