import SwiftUI

struct CheckinSheet: View {
    @Bindable var model: CheckinSheetModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.designRyft) private var designRyft
    @State private var confirmsDelete = false

    var body: some View {
        // t6 is in the Ryft light system (PR 4a) wherever it opens (Today, the history, the app's root router).
        if designRyft { ryftBody.environment(\.ryftScope, true) } else { sheet { existingForm } }
    }

    private var ryftBody: some View {
        sheet { ryftForm }
            .ryftTodaySheet(description: Text("When you don’t wear a watch overnight, RYFT uses this check-in to estimate sleep and recovery."),
                                   descriptionGap: 18)
    }

    private func sheet<Content: View>(@ViewBuilder form: () -> Content) -> some View {
        SheetFrame(Text("Morning check-in", comment: "Title of the morning check-in sheet."), closeLabel: Text("Cancel")) {
            PillButton(Text("Save"), size: .compact, systemImage: PillButton.Icon.confirm, busy: model.saving) {
                guard await model.save() else { return }
                if model.consentNotice != nil {
                    // Let the inline refusal appear before the app presents the consent gate.
                    try? await Task.sleep(for: .seconds(1))
                }
                dismiss()
            }
            .disabled(!model.canSave)
            .accessibilityIdentifier("checkin.save")
        } pinned: {
            if let notice = model.consentNotice {
                InlineMessage(message: notice, systemImage: "hand.raised", identifier: "checkin.consent")
            } else if let error = model.error {
                InlineMessage(message: error.message, systemImage: "exclamationmark.circle", details: error.details,
                              identifier: "checkin.error")
            } else if let validation = model.validation {
                InlineMessage(message: validation.message, systemImage: "clock", identifier: "checkin.validation", announces: false)
            }
        } content: {
            form().disabled(model.isWorking || model.consentNotice != nil)
        }
        .closeDisabled(model.isWorking)
        .interactiveDismissDisabled(model.isWorking)
        .alert(Text("Delete this check-in?", comment: "Confirmation before erasing a morning check-in."), isPresented: $confirmsDelete) {
            Button(role: .destructive) {
                Task { if await model.delete() { dismiss() } }
            } label: {
                Text("Delete")
            }
            .accessibilityIdentifier("checkin.delete.confirm")
            Button("Cancel", role: .cancel) {}
        }
        .presentationDetents([.large])
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("checkin.sheet")
        .onChange(of: model.bed) { _, _ in model.clearError() }
        .onChange(of: model.wake) { _, _ in model.clearError() }
        .onChange(of: model.quality) { _, _ in model.clearError() }
        .onChange(of: model.freshness) { _, _ in model.clearError() }
        .onChange(of: model.soreness) { _, _ in model.clearError() }
    }

    private var existingForm: some View {
        VStack(alignment: .leading, spacing: Theme.Metrics.sectionSpacing) {
            SleepDial(bed: $model.bed, wake: $model.wake, duration: model.duration)
                .frame(maxWidth: .infinity)
            if let zone = model.timeZoneName {
                note(Text("Times in \(zone)", comment: "The time zone used by the morning check-in's bedtime and wake time dial."))
            }
            rating(Text("How well did you sleep?", comment: "Morning check-in sleep quality question."),
                   value: $model.quality, word: CheckinSheetModel.qualityWord, identifier: "checkin.quality")
            rating(Text("How recovered do you feel?", comment: "Morning check-in freshness question."),
                   value: $model.freshness, word: CheckinSheetModel.freshnessWord, identifier: "checkin.freshness")
            VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
                heading(Text("Sore muscles?", comment: "Morning check-in soreness question."))
                SegmentedPicker(selection: $model.soreness, options: [false, true], look: .inkFill) { sore in
                    sore ? String(localized: "Yes", comment: "Yes answer to the soreness question.")
                        : String(localized: "No", comment: "No answer to the soreness question.")
                }
                .accessibilityIdentifier("checkin.soreness")
            }
            Button {
                model.skip()
                dismiss()
            } label: {
                (model.canSkip ? Text("Skip") : Text("Cancel"))
                    .font(.ryft(.button))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: Theme.Metrics.minHitTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("checkin.skip")
            if model.canDelete {
                Button(role: .destructive) { confirmsDelete = true } label: {
                    Text("Delete check-in", comment: "Action to delete a saved morning check-in.")
                        .frame(minHeight: Theme.Metrics.minHitTarget)
                }
                .accessibilityIdentifier("checkin.edit.delete")
            }
        }
    }

    private var ryftForm: some View {
        VStack(alignment: .leading, spacing: Theme.Ryft.space(5)) {
            GroupedCard(Text("Time in bed")) {
                SleepDial(bed: $model.bed, wake: $model.wake, duration: model.duration)
                    .frame(maxWidth: .infinity)
                    .padding(Theme.Ryft.space(4))
            }
            if let zone = model.timeZoneName {
                note(Text("Times in \(zone)", comment: "The time zone used by the morning check-in's bedtime and wake time dial."))
            }
            rating(Text("How well did you sleep?", comment: "Morning check-in sleep quality question."),
                   value: $model.quality, word: CheckinSheetModel.qualityWord, identifier: "checkin.quality")
            rating(Text("How recovered do you feel?", comment: "Morning check-in freshness question."),
                   value: $model.freshness, word: CheckinSheetModel.freshnessWord, identifier: "checkin.freshness")
            VStack(alignment: .leading, spacing: Theme.Ryft.space(2)) {
                heading(Text("Sore muscles?", comment: "Morning check-in soreness question."))
                SegmentedPicker(selection: $model.soreness, options: [false, true], look: .inkFill, width: .content) { sore in
                    sore ? String(localized: "Yes", comment: "Yes answer to the soreness question.")
                        : String(localized: "No", comment: "No answer to the soreness question.")
                }
                .accessibilityIdentifier("checkin.soreness")
            }
            ryftActions
        }
    }

    private func rating(_ title: Text, value: Binding<Int?>, word: @escaping @MainActor (Int) -> String, identifier: String) -> some View {
        VStack(alignment: .leading, spacing: designRyft ? Theme.Ryft.space(2) : Theme.Metrics.itemSpacing) {
            heading(title).accessibilityHidden(true)
            EffortScale(value: value, label: title, word: word, identifier: identifier)
        }
    }

    private func heading(_ title: Text) -> some View {
        Group {
            if designRyft {
                // t6 question labels (97:2056 and 97:2064).
                title.ryftType(.bodySmall).foregroundStyle(Theme.Ryft.muted)
            } else {
                title.font(.ryft(.headline)).foregroundStyle(Theme.textPrimary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityAddTraits(.isHeader)
    }

    /// "Times in …": `callout` `textSecondary`; with the Ryft light system Body Small 14 `muted`.
    @ViewBuilder private func note(_ text: Text) -> some View {
        if designRyft {
            text.ryftType(.bodySmall).foregroundStyle(Theme.Ryft.muted)
        } else {
            text.font(.ryft(.callout)).foregroundStyle(Theme.textSecondary)
        }
    }

    /// Skip (or Cancel) and Delete with the Ryft light system: `PillButton`'s Ryft branch (`RyftButtonLabel`, 96:792–796),
    /// the secondary button (`panel`, 1 pt `line`, `ink` label, 52 pt), full width, muted while the sheet is disabled. Delete
    /// is the same button: a destructive action is said in words and by the confirmation, never by hue (ADR 0031 §3). Same
    /// actions and identifiers as the Nocturne pair.
    @ViewBuilder private var ryftActions: some View {
        HStack(spacing: 6) {
            RyftStatusMark(state: .pending)
            Text("Estimated from your morning check-in.")
                .ryftType(.utility).foregroundStyle(Theme.Ryft.muted)
        }
        // Keep Skip and the edit-only Delete in the scrolling form above the pinned Save.
        PillButton(model.canSkip ? Text("Skip") : Text("Cancel"), style: .secondary) {
            model.skip()
            dismiss()
        }
        .accessibilityIdentifier("checkin.skip")
        if model.canDelete {
            PillButton(Text("Delete check-in", comment: "Action to delete a saved morning check-in."), style: .destructive) {
                confirmsDelete = true
            }
            .accessibilityIdentifier("checkin.edit.delete")
        }
    }
}

#Preview("Morning check-in sheet · AX3") {
    let store = RecoveryCheckinStore(env: .preview(flags: [.recoveryCheckin: true]))
    let status = RecoveryStatus(date: store.today, source: .none, confidence: nil, recoveryScore: nil, needsCheckin: true,
                                checkin: nil, suggestedBedtime: "22:10", suggestedWakeTime: "05:40", suggestionBasis: .checkins7d)
    CheckinSheet(model: CheckinSheetModel(store: store, status: status, canSkip: true))
        .preferredColorScheme(.dark)
        .environment(\.dynamicTypeSize, .accessibility3)
}

#Preview("Morning check-in sheet · Ryft light") {
    let store = RecoveryCheckinStore(env: .preview(flags: [.recoveryCheckin: true]))
    let status = RecoveryStatus(date: store.today, source: .none, confidence: nil, recoveryScore: nil, needsCheckin: true,
                                checkin: nil, suggestedBedtime: "22:10", suggestedWakeTime: "05:40", suggestionBasis: .checkins7d)
    CheckinSheet(model: CheckinSheetModel(store: store, status: status, canSkip: true))
        .ryftDesignPreview()
}

#Preview("Morning check-in sheet · Ryft light · AX3") {
    let store = RecoveryCheckinStore(env: .preview(flags: [.recoveryCheckin: true]))
    let status = RecoveryStatus(date: store.today, source: .none, confidence: nil, recoveryScore: nil, needsCheckin: true,
                                checkin: nil, suggestedBedtime: "22:10", suggestedWakeTime: "05:40", suggestionBasis: .checkins7d)
    CheckinSheet(model: CheckinSheetModel(store: store, status: status, canSkip: true))
        .ryftDesignPreview()
        .environment(\.dynamicTypeSize, .accessibility3)
}

/// The phone (UTC+14) is always a day ahead of the account (UTC−11): its morning is the account's future, refused.
#Preview("Morning check-in sheet · day not open yet") {
    let store = RecoveryCheckinStore(env: .preview(flags: [.recoveryCheckin: true]),
                                     accountClock: { AccountClock(accountTimeZone: "Pacific/Pago_Pago") })
    let status = RecoveryStatus(date: store.today, source: .none, confidence: nil, recoveryScore: nil, needsCheckin: true,
                                checkin: nil, suggestedBedtime: "22:10", suggestedWakeTime: "05:40", suggestionBasis: .checkins7d)
    CheckinSheet(model: CheckinSheetModel(store: store, status: status, canSkip: true,
                                          timeZone: TimeZone(identifier: "Pacific/Kiritimati") ?? .gmt))
        .preferredColorScheme(.dark)
}
