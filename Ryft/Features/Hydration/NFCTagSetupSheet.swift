import SwiftUI

struct NFCTagSetupSheet: View {
    enum Mode {
        case setup
        case edit(Int)
        case restore(Int?)

        var title: Text {
            switch self {
            case .setup: Text("Set up sticker")
            case .edit: Text("Edit sticker")
            case .restore: Text("This sticker was deleted.")
            }
        }

        var revision: Int? {
            switch self {
            case .setup: 0
            case .edit(let revision): revision
            case .restore(let revision): revision
            }
        }

        var isSetup: Bool {
            if case .setup = self { return true }
            return false
        }

        var buttonTitle: Text {
            if case .restore = self { return Text("Restore") }
            return Text("Save")
        }

        var writeTitle: Text? {
            switch self {
            case .setup: Text("Write sticker")
            case .edit: Text("Write again")
            case .restore: nil
            }
        }
    }

    let store: HydrationStore
    let tagID: UUID
    let mode: Mode
    let source: AnalyticsHydrationSource
    let didSave: ((Bool) -> Void)?
    private let direction: DirectionHydrationAdapter?
    private let writer: any NFCTagWriter

    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.appEnvironment) private var env
    @State private var draft: NFCTagDraft
    @State private var selectedPreset: Int?
    @State private var customVolume: String
    @State private var caffeine = ""
    @State private var logNow = true
    @State private var validationRequested = false
    @State private var saving = false
    @State private var saveFailed = false
    @State private var pendingWrite: UUID?
    @State private var writingSticker = false
    @State private var writeResult: Result<Void, NFCTagWriteError>?
    @State private var overwriteRequest: OverwriteRequest?
    @State private var confirmedOverwrite: OverwriteRequest?

    private struct OverwriteRequest: Identifiable {
        let id = UUID()
        let contents: HydrationTagContents
        let account: AccountBinding
    }

    init(store: HydrationStore, tagID: UUID, mode: Mode, source: AnalyticsHydrationSource, preset: HydrationTag? = nil,
         writer: any NFCTagWriter = NFCTagWriterService(), writeError: NFCTagWriteError? = nil,
         direction: DirectionHydrationAdapter? = nil, didSave: ((Bool) -> Void)? = nil) {
        self.store = store
        self.tagID = tagID
        self.mode = mode
        self.source = source
        self.didSave = didSave
        self.direction = direction
        self.writer = writer
        let draft = NFCTagDraft(tag: preset)
        let volume = draft.volumeMl ?? 500
        let isPreset = NFCTagDraft.volumePresets.contains(volume)
        _draft = State(initialValue: draft)
        _selectedPreset = State(initialValue: isPreset ? volume : nil)
        _customVolume = State(initialValue: isPreset && direction == nil ? "" : String(volume))
        _writeResult = State(initialValue: writeError.map { .failure($0) })
    }

    private var currentMode: Mode {
        if mode.isSetup, store.isTombstoned(tagID) {
            return .restore(store.restoreRevision(for: tagID))
        }
        if case .restore(nil) = mode {
            return .restore(store.restoreRevision(for: tagID))
        }
        return mode
    }

    private var existingWrite: UUID? {
        guard let pendingWrite, store.isTrackingTagWrite(pendingWrite) else { return nil }
        return pendingWrite
    }

    var body: some View {
        if let direction, currentMode.isSetup {
            directionForm(direction)
        } else {
            legacy
        }
    }

    private func directionForm(_ adapter: DirectionHydrationAdapter) -> some View {
        let form = DirectionHydrationAdapter.Setup(draft: $draft, volume: $customVolume, caffeine: $caffeine, logNow: $logNow,
                                                   editing: existingWrite == nil, writing: writingSticker, saving: saving,
                                                   result: writeResult, problem: message, write: {
            guard mayStart else { return }
            writeResult = nil
            writingSticker = true
        }, save: {
            guard mayStart else { return }
            validationRequested = true
            if draft.input(revision: 0) != nil { saving = true }
        })
        return adapter.setup(tagID, form: form)
            .task(id: saving) { if saving { await save() } }
            .task(id: writingSticker) { if writingSticker { await writeSticker() } }
            .sheet(item: $overwriteRequest) { request in
                Group {
                    if request.account.isCurrent(in: env), adapter.ownsSetup(tagID) {
                        adapter.overwrite(request.contents, confirm: {
                            guard overwriteRequest?.id == request.id, request.account.isCurrent(in: env), mayStart else { return }
                            overwriteRequest = nil
                            confirmedOverwrite = request
                            writingSticker = true
                        }, cancel: {
                            if overwriteRequest?.id == request.id { overwriteRequest = nil }
                        })
                    }
                }
                .directionPresented().presentedRoot()
            }
    }

    private var mayStart: Bool {
        !saving && !writingSticker && direction?.ownsSetup(tagID) == true && store.scanDataAllowed
    }

    private var legacy: some View {
        SheetFrame(currentMode.title) {
            VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
                form
                    .disabled(saving || existingWrite != nil || writingSticker)
                if let title = currentMode.writeTitle {
                    GroupedCard {
                        GroupedRow.action(title, icon: "wave.3.right", busy: writingSticker,
                                          identifier: "hydration.sticker.write") {
                            writeResult = nil
                            writingSticker = true
                        }
                        .disabled(saving || !store.scanAvailable)
                    }
                    stickerWriteFeedback
                }
                if let message {
                    InlineMessage(message: message, systemImage: "exclamationmark.circle",
                                  details: saveFailed ? store.syncFailureDetails : nil)
                }
                PillButton(currentMode.buttonTitle, systemImage: PillButton.Icon.confirm, busy: saving) {
                    validationRequested = true
                    if let revision = currentMode.revision, draft.input(revision: revision) != nil { saving = true }
                }
                .disabled(currentMode.revision == nil || writingSticker)
            }
            .frame(maxWidth: SubpageSpec.maxContentWidth)
            .frame(maxWidth: .infinity)
        }
        .closeDisabled(saving || writingSticker)
        .interactiveDismissDisabled(saving || writingSticker)
        .presentationDetents([.large])
        .onAppear {
            if let amount = draft.caffeineMg {
                caffeine = String(amount).replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".")
            }
        }
        .task(id: saving) {
            if saving { await save() }
        }
        .task(id: writingSticker) {
            if writingSticker { await writeSticker() }
        }
        .confirmationDialog("Overwrite sticker?", isPresented: Binding(get: { overwriteRequest != nil }, set: {
            if !$0 { overwriteRequest = nil }
        }), titleVisibility: .visible, presenting: overwriteRequest) { request in
            Button("Overwrite", role: .destructive) {
                guard request.account.isCurrent(in: env) else { return }
                confirmedOverwrite = request
                writingSticker = true
            }
            Button("Cancel", role: .cancel) {}
        } message: { request in
            switch request.contents.kind {
            case .otherSticker(let id):
                if let name = store.tag(id)?.name ?? store.deletedTagSnapshot(id)?.name {
                    Text("This sticker is set up as “\(name)”.")
                } else {
                    Text("This sticker is set up for another drink.")
                }
            case .foreign:
                Text("This sticker holds other content.")
            }
        }
    }

    @ViewBuilder private var stickerWriteFeedback: some View {
        switch writeResult {
        case .success:
            InlineMessage(message: String(localized: "Sticker written."), systemImage: "checkmark.circle")
        case .failure(let error) where error != .cancelled:
            InlineMessage(message: error.message, systemImage: "exclamationmark.circle")
        default:
            EmptyView()
        }
    }

    private var canContinue: Bool {
        if source == .nfc, !store.scanDataAllowed { return false }
        guard let direction else { return true }
        return !Task.isCancelled && direction.ownsSetup(tagID)
    }

    private func writeSticker() async {
        defer {
            confirmedOverwrite = nil
            writingSticker = false
        }
        guard canContinue else { return }
        let account = AccountBinding(env)
        guard store.scanAvailable, currentMode.writeTitle != nil else { return }
        if let confirmedOverwrite, confirmedOverwrite.account != account { return }
        let result: Result<Void, NFCTagWriteError>
        do {
            try await writer.write(tagID: tagID, confirming: confirmedOverwrite?.contents)
            result = .success(())
        } catch {
            result = .failure(error as? NFCTagWriteError ?? .unsupported)
        }
        guard !Task.isCancelled, account.isCurrent(in: env), store.scanAvailable, canContinue else { return }
        if case .failure(.needsOverwrite(let contents)) = result {
            overwriteRequest = OverwriteRequest(contents: contents, account: account)
        } else {
            writeResult = result
        }
    }

    private var form: some View {
        GroupedCard {
            GroupedRow.value(Text("Sticker ID"),
                             value: Text(verbatim: String(tagID.uuidString.prefix(8))).font(.ryft(.caption)).monospaced(),
                             identifier: "hydration.sticker.id")
                .accessibilityValue(Text(verbatim: tagID.uuidString))
            FormField(Text("Name")) {
                TextField(text: $draft.name, prompt: Text("Sticker name").fieldPrompt(), axis: .vertical) { Text("Name") }
            }
            volumePicker
            if selectedPreset == nil {
                FormField(Text("Custom volume (ml)")) {
                    TextField("Custom volume (ml)", text: $customVolume)
                        .keyboardType(.numberPad)
                        .onChange(of: customVolume) { _, value in
                            draft.volumeMl = Int(value.trimmingCharacters(in: .whitespacesAndNewlines))
                        }
                }
            }
            GroupedRow.menu(Text("Drink type"), value: HydrationLabels.drink(draft.drinkType)) {
                Picker("Drink type", selection: $draft.drinkType) {
                    if HydrationDrinkType(rawValue: draft.drinkType) == nil {
                        HydrationLabels.drink(draft.drinkType).tag(draft.drinkType)
                    }
                    ForEach(HydrationDrinkType.allCases, id: \.self) { type in
                        HydrationLabels.drink(type.rawValue).tag(type.rawValue)
                    }
                }
            }
            GroupedRow.menu(Text("Logging mode"), value: HydrationLabels.mode(draft.mode)) {
                Picker("Logging mode", selection: $draft.mode) {
                    HydrationLabels.mode(.instant).tag(HydrationDefaultMode.instant)
                    HydrationLabels.mode(.askHalf).tag(HydrationDefaultMode.askHalf)
                }
            }
            GroupedRow.toggle(Text("Include caffeine"), isOn: $draft.hasCaffeine)
            if draft.hasCaffeine {
                FormField(Text("Caffeine (mg)")) {
                    TextField("Caffeine (mg)", text: $caffeine)
                        .keyboardType(.decimalPad)
                        .onChange(of: caffeine) { _, value in
                            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
                            draft.caffeineMg = Double(trimmed.replacingOccurrences(of: locale.decimalSeparator ?? ".", with: "."))
                        }
                }
            }
            if currentMode.isSetup {
                GroupedRow.toggle(Text("Log a drink now"), isOn: $logNow)
            }
        }
    }

    private var volumePicker: some View {
        let selection = Binding<Int?>(get: { selectedPreset }, set: { preset in
            selectedPreset = preset
            draft.volumeMl = preset ?? Int(customVolume.trimmingCharacters(in: .whitespacesAndNewlines))
        })
        let title = Text("Volume")
        let value = selectedPreset.map { HydrationLabels.volume($0, locale: locale) } ?? Text("Custom")
        return GroupedRow.menu(title, value: value) {
            Picker(selection: selection) {
                ForEach(NFCTagDraft.volumePresets, id: \.self) { volume in
                    HydrationLabels.volume(volume, locale: locale).tag(Optional(volume))
                }
                Text("Custom").tag(nil as Int?)
            } label: { title }
        }
    }

    private var message: String? {
        if currentMode.revision == nil { return String(localized: "The sticker can be restored after its deletion syncs.") }
        if validationRequested {
            if !draft.validName { return String(localized: "Enter a name with 1–60 characters.") }
            if !draft.validVolume { return String(localized: "Enter a volume from 50 to 3,000 ml.") }
            if !draft.validCaffeine { return String(localized: "Enter a caffeine amount from 0 to 1,000 mg.") }
        }
        if let problem = store.lastProblem {
            if case .tagDeleted(let id) = problem, id == tagID, !currentMode.isSetup { return nil }
            return problem.message
        }
        if saveFailed {
            if let reason = store.syncState.issueMessage { return reason }
            return String(localized: "The sticker couldn’t be saved. Try again.")
        }
        return nil
    }

    private func save() async {
        defer { saving = false }
        let mode = currentMode
        guard canContinue else { return }
        let account = AccountBinding(env)
        guard store.scanAvailable, let revision = mode.revision, let input = draft.input(revision: revision) else { return }
        saveFailed = false
        if existingWrite == nil {
            switch mode {
            case .setup: pendingWrite = store.setUpTag(tagID, input: input, source: source)
            case .edit: pendingWrite = store.updateTag(tagID, input: input)
            case .restore: pendingWrite = store.restoreTag(tagID, input: input, source: source)
            }
        }
        await store.sync()
        guard !Task.isCancelled, account.isCurrent(in: env), store.scanAvailable, canContinue else { return }
        guard let pendingWrite, store.confirmedTag(for: pendingWrite) != nil else {
            saveFailed = true
            return
        }
        if let didSave {
            didSave(mode.isSetup && logNow)
        } else {
            dismiss()
        }
    }
}

#Preview("Set up sticker") {
    HydrationMock.setup(.setup)
}

#Preview("Edit sticker") {
    HydrationMock.setup(.edit(1))
}

#Preview("Sticker write error") {
    HydrationMock.setup(.edit(1), writeError: .readOnly)
}

#Preview("Restore sticker") {
    HydrationMock.setup(.restore(2))
}
