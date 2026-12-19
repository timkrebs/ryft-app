import SwiftUI

/// Step 6 (ui.md §8.2; PR 6 C §4.14, c-23d): progress and the result, from the account's import job. Never a spinner or a
/// blocking overlay: a lead line (a ringed glyph and the state's word), a thin determinate bar and counts. Close leaves the
/// page and the import continues; a failed item is a word with its reason and one Retry. Nothing says "Done" before the
/// platform confirmed it: offline the upload waits and says so; saved on this iPhone says that.
struct ImportResultView: View {
    @Bindable var model: ImportFlowModel

    var body: some View {
        ImportStepScaffold(model: model, step: .result, showsBar: Self.hasButtons(model.job)) {
            if model.blockedByRunningJob, model.job?.isFinished == false {
                ImportNoteLine(systemImage: "info.circle", text: String(
                    localized: "An import is in progress. Finish it before starting another.",
                    comment: "Training import: one import at a time."))
            }
            ImportResultStatus(model: model)
        } bottom: {
            ImportResultButtons(model: model)
        }
        .modifier(ImportResultPresentation(model: model))
        .alert(Text("Discard the saved import?", comment: "Training import S2: the confirmation's title."),
               isPresented: $model.confirmsDiscardJob) {
            Button(role: .destructive) {
                model.discardJob()
            } label: {
                Text("Discard")
            }
            .accessibilityIdentifier("import.discardJob.confirm")
            Button(role: .cancel) {} label: { Text("Cancel") }
        } message: {
            Text("Nothing more is uploaded from it. Anything already imported stays in RYFT. The file itself is not changed.",
                 comment: "Training import S2: what discarding a saved import does.")
        }
    }

    /// Whether the pinned bar has anything: nothing while the job prepares or uploads (the received-file link shows only
    /// with a finished job).
    static func hasButtons(_ job: ImportJobStatus?) -> Bool {
        switch job?.phase {
        case .finished?: true
        case .paused?: true
        case nil, .preparing?, .uploading?: false
        }
    }
}

/// Both presentations announce the same result changes.
struct ImportResultPresentation: ViewModifier {
    @Bindable var model: ImportFlowModel
    var isCurrent: () -> Bool = { true }

    func body(content: Content) -> some View {
        let job = model.job
        return content
            // The result is shown: without refused items the resume row goes; with them (I4) it stays until Done.
            .task(id: [job?.isFinished, job?.hasRejected]) { if isCurrent() { model.resultShown() } }
            // VoiceOver hears the lead line as the state changes (offline, a retry, a hold, refused items), and the result as
            // it arrives; the notices under the lead stay quiet (`announces: false`), so it's said once.
            .onChange(of: job?.phase) { old, _ in
                if isCurrent(), let line = ImportResultText.announcement(from: old, to: job) { model.deps.announce(line) }
            }
    }
}

/// The paused and rejected states keep these rows inside the Direction container until their frames land.
struct ImportResultStatus: View {
    let model: ImportFlowModel
    var isCurrent: () -> Bool = { true }
    @State private var showsRejected = false
    @State private var showsDuplicates = false
    /// The lead word: 20 Light, growing with Dynamic Type like `.title3` (Report a problem's headline).
    @ScaledMetric(relativeTo: .title3) private var leadSize: CGFloat = ImportLayout.leadSize

    private var job: ImportJobStatus? { model.job }

    // MARK: States

    @ViewBuilder
    var body: some View {
        switch job?.phase {
        case nil, .preparing?:
            lead(systemImage: "hourglass")
            VStack(alignment: .leading, spacing: ImportLayout.lineGap) {
                ImportProgressBar(fraction: 0, showsFill: false)
                if let pending = job?.exercises.pending, pending > 0 {
                    line(String(localized: "Creating \(pending) custom exercises…", comment: "Training import I1."))
                }
                line(String(localized: "Preparing your import…", comment: "Training import I1."))
            }
        case .uploading?:
            if let job { uploading(job) }
        case let .paused(pause)?:
            if let job { paused(job, pause) }
        case .finished?:
            if let job { finished(job) }
        }
    }

    /// The lead line (c-23d): a 44 pt ring with the state's glyph, 12, the state's word (`ImportResultText.lead`) at 20
    /// Light. `attention`: the glyph in `warning` (some items weren't imported); the word says it too.
    private func lead(systemImage: String, attention: Bool = false) -> some View {
        let text = ImportResultText.lead(job?.phase, hasRejected: job?.hasRejected ?? false)
        return HStack(spacing: ImportLayout.leadGap) {
            Image(systemName: systemImage)
                .font(.system(size: IconDisc.glyphSize + 4, weight: .light))
                .foregroundStyle(attention ? Theme.warning : Theme.textPrimary)
                .frame(width: ImportLayout.leadCircle, height: ImportLayout.leadCircle)
                .overlay { Circle().strokeBorder(Theme.textPrimary.opacity(IconDisc.ringOpacity), lineWidth: IconDisc.ringWidth) }
                .accessibilityHidden(true)
            Text(verbatim: text)
                .font(.ryftNumber(size: leadSize, weight: .light))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
        }
        .accessibilityElement(children: .combine)
    }

    private func line(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.ryft(.callout))
            .monospacedDigit()
            .foregroundStyle(Theme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// I2: the bar fills by items; "8 of 12 workouts".
    @ViewBuilder
    private func uploading(_ job: ImportJobStatus) -> some View {
        lead(systemImage: "arrow.up")
        progress(job, paused: false)
        GroupFooter(Text("You can close this. The import continues while RYFT is open and picks up where it stopped.",
                         comment: "Training import I2."))
    }

    /// The bar, the count under it and "Plan: done"; one VoiceOver element: "Import progress", "33 percent, 40 of 120
    /// workouts".
    private func progress(_ job: ImportJobStatus, paused: Bool) -> some View {
        VStack(alignment: .leading, spacing: ImportLayout.lineGap) {
            ImportProgressBar(fraction: job.progress, isPaused: paused)
            if job.sessions.total > 0 {
                line(String(localized: "\(job.sessions.done) of \(job.sessions.total) workouts", comment: "Training import I2: progress."))
            }
            if job.plans.total > 0, job.plans.pending == 0 {
                line(String(localized: "Plan: done", comment: "Training import I2: the plan is uploaded."))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Import progress", comment: "Training import, VoiceOver: the progress bar."))
        .accessibilityValue(Text(verbatim: ImportResultText.progressValue(job)))
        .accessibilityIdentifier("import.progress")
    }

    @ViewBuilder
    private func paused(_ job: ImportJobStatus, _ pause: ImportPause) -> some View {
        switch pause {
        case .offline:
            // Not "Importing…": nothing moves until the connection is back, and the words say so.
            lead(systemImage: "wifi.slash")
            progress(job, paused: true)
            InlineMessage(message: String(localized: "You're offline. Your import is kept on this iPhone and continues when you're back online.",
                                          comment: "Training import I6."),
                          systemImage: "wifi.slash", caption: ImportResultText.keptLimits, identifier: "import.offline",
                          announces: false)
        case let .retrying(at):
            lead(systemImage: "pause")
            progress(job, paused: true)
            retrying(job, at: at)
        case .gated where model.gateAsksForStep:
            lead(systemImage: "pause")
            progress(job, paused: true)
            InlineMessage(message: String(localized: "The upload paused.", comment: "Training import I5."),
                          systemImage: "hand.raised",
                          details: job.lastFailure?.details,
                          caption: String(localized: "RYFT needs your answer before it sends anything. Your import is kept on this iPhone and continues afterwards.",
                                          comment: "Training import I8: a consent or invite step holds the upload.")
                              + " " + ImportResultText.keptLimits,
                          identifier: "import.gated", severity: .attention, announces: false)
        case .gated:
            // No step to take (just agreed, RYFT's word still out; the policy in force not known yet; the account not
            // known yet): calm, as Devices & sync says "Paused", and named by its cause.
            lead(systemImage: "pause")
            progress(job, paused: true)
            InlineMessage(message: String(localized: "The upload paused.", comment: "Training import I5."),
                          systemImage: "pause",
                          details: job.lastFailure?.details,
                          caption: [ImportResultText.gatedWaiting(model.gatedPauseCause ?? .other), ImportResultText.keptLimits]
                              .compactMap { $0 }.joined(separator: " "),
                          identifier: "import.gatedWaiting", announces: false)
        case .notAvailable:
            // Calm and final for now: no error styling, no Try again. RYFT asks again when the app opens.
            lead(systemImage: "tray.and.arrow.down")
            VStack(alignment: .leading, spacing: ImportLayout.lineGap) {
                Text("Your import is saved on this iPhone.", comment: "Training import I9.")
                    .font(.ryft(.headline))
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("import.result")
                line(String(localized: "Importing isn't available for your account right now. RYFT checks again when you open the app, and sends it once it is.",
                            comment: "Training import I9: not an error, nothing to do."))
                GroupFooter(Text(verbatim: ImportResultText.keptLimits))
            }
        case .held:
            // A 403 this build doesn't know: nothing for the user to answer, so no consent or gate words.
            lead(systemImage: "pause")
            progress(job, paused: true)
            InlineMessage(message: String(localized: "The upload is paused. RYFT will try again later.",
                                          comment: "Training import: a refusal with no step for the user (an unknown 403)."),
                          systemImage: "pause.circle",
                          details: job.lastFailure?.details,
                          caption: ImportResultText.keptLimits, identifier: "import.held", announces: false)
        case .needsConfirmation:
            lead(systemImage: "pause")
            progress(job, paused: true)
            InlineMessage(message: String(localized: "The rest of your import is kept on this iPhone. Try again to send it.",
                                          comment: "Training import: Try again sends the pending rest."),
                          systemImage: "pause.circle",
                          retry: { if isCurrent() { await model.deps.uploader.tryAgain() } },
                          caption: ImportResultText.keptLimits, identifier: "import.confirmUpload", announces: false)
        case .needsAttention:
            // The platform refused everything in the last pass; the rest is still pending. Not "Importing…": nothing
            // moves until Try again (ui.md I4, the resume row's "Import needs attention").
            lead(systemImage: "exclamationmark", attention: true)
            progress(job, paused: true)
            InlineMessage(message: String(localized: "Some items weren't accepted, so the upload stopped.",
                                          comment: "Training import: the platform refused every request of the last pass."),
                          systemImage: "exclamationmark.circle",
                          details: job.lastFailure?.details,
                          retry: { if isCurrent() { await model.deps.uploader.tryAgain() } },
                          caption: String(localized: "The rest of your import is kept on this iPhone. Try again to send it.",
                                          comment: "Training import: Try again sends the pending rest.")
                              + " " + ImportResultText.keptLimits,
                          identifier: "import.tryAgain", severity: .attention, announces: false)
            if job.hasRejected { rejected(job) }
        case .waitingForAccount:
            // A final 401 or an account deletion: the job goes with the account's data, so nothing resumes it.
            lead(systemImage: "person.crop.circle.badge.exclamationmark", attention: true)
            InlineMessage(message: String(localized: "This import can't continue.", comment: "Training import I7: signed out mid-upload."),
                          systemImage: "person.crop.circle.badge.exclamationmark",
                          details: job.lastFailure?.details,
                          caption: String(localized: "Sign in and pick the file again. Nothing is imported twice.",
                                          comment: "Training import I7: re-importing is safe, the ids are the same."),
                          identifier: "import.account", severity: .attention, announces: false)
        }
    }

    /// I5: "The upload paused." with a `Retry-After` countdown in text only.
    private func retrying(_ job: ImportJobStatus, at: Date?) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let seconds = at.map { max(0, Int($0.timeIntervalSince(context.date).rounded(.up))) }
            InlineMessage(message: String(localized: "The upload paused.", comment: "Training import I5."),
                          systemImage: "wifi.exclamationmark",
                          details: job.lastFailure?.details,
                          retry: { if isCurrent() { await model.deps.uploader.tryAgain() } },
                          caption: (seconds.map { $0 > 0
                              ? String(localized: "Trying again in \($0)\u{00A0}seconds", comment: "Training import I5: a Retry-After countdown.")
                              : String(localized: "Your import is kept on this iPhone. RYFT retries when the connection is back.",
                                       comment: "Training import I5.") }
                              ?? String(localized: "Your import is kept on this iPhone. RYFT retries when the connection is back.",
                                        comment: "Training import I5.")) + " " + ImportResultText.keptLimits,
                          identifier: "import.retry", announces: false)
        }
    }

    /// I3 and I4: the lead line, the sentence, then the counts as value rows; what was refused and what looked like a
    /// duplicate as disclosure groups under them.
    @ViewBuilder
    private func finished(_ job: ImportJobStatus) -> some View {
        VStack(alignment: .leading, spacing: ImportLayout.lineGap) {
            if job.hasRejected {
                lead(systemImage: "exclamationmark", attention: true)
            } else {
                lead(systemImage: "checkmark")
            }
            Text(verbatim: ImportResultText.sentence(job))
                .font(.ryft(.callout))
                .monospacedDigit()
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("import.result")
        }
        GroupedCard(nil, footer: job.sessionsImported > 0
                    ? Text("Past strain on these days is being recalculated. It may take a minute to show.",
                           comment: "Training import I3: after history was imported.") : nil) {
            // c-23d's order: what was imported, what was already there, what was skipped.
            GroupedRow.value(Text("Workouts imported"), value: Text(verbatim: "\(job.sessionsImported)"))
            // Only plans written: one left as it is in RYFT (changed there since) counts under "Left as it is in RYFT".
            if job.plansImported > 0 {
                let names = job.planSummaries.filter(\.isImported).map(ImportResultText.plan)
                GroupedRow.value(Text("Plans imported", comment: "Training import I3: the count of plans imported."),
                                 value: Text(verbatim: "\(job.plansImported)"),
                                 detail: names.isEmpty ? nil : Text(verbatim: names.joined(separator: "\n")))
            }
            if job.skipped.alreadyImported > 0 {
                GroupedRow.value(Text("Already in RYFT"),
                                 value: Text("\(job.skipped.alreadyImported) left as they were",
                                             comment: "Training import I3: workouts already in RYFT, left unchanged; their count."))
            }
            if job.leftAsIs > 0 {
                GroupedRow.value(Text("Left as it is in RYFT"), value: Text(verbatim: "\(job.leftAsIs)"),
                                 detail: Text("You changed these in RYFT, so your version stays.",
                                              comment: "Training import I3: newer_on_server, why the file's version was not applied."))
            }
            if job.skipped.skippedSets > 0 {
                GroupedRow.value(Text("Sets skipped"), value: Text(verbatim: "\(job.skipped.skippedSets)"),
                                 detail: Text("No weight or reps.", comment: "Training import I3: why sets are skipped."))
            }
        }
        if job.hasRejected { rejected(job) }
        if !job.duplicatesFound.isEmpty { duplicatesFound(job) }
    }

    /// I4: "Not imported (3)", opening to a row per refused item with its reason and Details.
    private func rejected(_ job: ImportJobStatus) -> some View {
        GroupedCard {
            disclosure(String(localized: "Not imported (\(job.rejected.count))", comment: "Training import I4: the list's header."),
                       isOpen: $showsRejected, identifier: "import.rejected")
            if showsRejected {
                ForEach(job.rejected) { ImportRejectionRow(item: $0) }
            }
        }
    }

    private func duplicatesFound(_ job: ImportJobStatus) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            GroupedCard {
                disclosure(String(localized: "\(job.duplicatesFound.count) workouts looked like ones you already logged and were skipped",
                                  comment: "Training import: duplicates found by the upload's own check."),
                           isOpen: $showsDuplicates, identifier: "import.duplicatesFound")
                if showsDuplicates {
                    ForEach(job.duplicatesFound) { item in
                        GroupedRow.value(Text(verbatim: item.title),
                                         value: Text(verbatim: item.date.map { Fmt.date($0) } ?? ""))
                    }
                }
            }
            ImportTextButton(title: String(localized: "Import these too", comment: "Training import: send the duplicates anyway."),
                             identifier: "import.importDuplicates") {
                Task { if isCurrent() { await model.importDuplicatesFound() } }
            }
        }
    }

    /// A disclosure row: the title, and a chevron that turns; "Expanded" or "Collapsed" for VoiceOver.
    private func disclosure(_ title: String, isOpen: Binding<Bool>, identifier: String) -> some View {
        Button {
            isOpen.wrappedValue.toggle()
        } label: {
            HStack(spacing: GroupedListSpec.rowSpacing) {
                Text(verbatim: title)
                    .font(.ryft(.callout))
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.down")
                    .font(.system(size: GroupedListSpec.chevronSize, weight: .semibold))
                    .rotationEffect(.degrees(isOpen.wrappedValue ? 180 : 0))
                    .foregroundStyle(Theme.textPrimary.opacity(GroupedListSpec.accessoryOpacity))
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, GroupedListSpec.rowInset)
            .padding(.vertical, GroupedListSpec.textPadding)
            .frame(minHeight: GroupedListSpec.rowMinHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(isOpen.wrappedValue ? Text("Expanded") : Text("Collapsed"))
        .accessibilityIdentifier(identifier)
        .groupedRowHairline()
    }
}

struct ImportResultButtons: View {
    let model: ImportFlowModel
    var allowsDiscard: () -> Bool = { true }
    var isCurrent: () -> Bool = { true }
    private var job: ImportJobStatus? { model.job }

    /// One primary and at most one secondary (c-23d): I3 Open history, then Open plan; I4 Retry, then Done. Saved on this
    /// iPhone and paused: Done; a gate: Continue in RYFT; each with Discard under it as a text action (C §2.6: a
    /// destructive pill only where it is a page's only action).
    @ViewBuilder
    var body: some View {
        if let name = model.waitingFileName(), job?.isFinished == true {
            ImportTextButton(title: String(localized: "Open the file you just received", comment: "Training import: a file arrived meanwhile (E9).")) {
                Task { if isCurrent() { await model.openReceivedFile() } }
            }
            .accessibilityHint(Text(verbatim: name))
        }
        switch job?.phase {
        case .finished?:
            if let job, job.hasRejected {
                ImportStepButton(title: String(localized: "Retry \(job.rejected.count)", comment: "Training import I4: send the failed items again."),
                                 identifier: "import.retryRejected", systemImage: PillButton.Icon.retry) {
                    Task { if isCurrent() { await model.retryRejected() } }
                }
                ImportSecondaryButton(title: String(localized: "Done"), identifier: "import.done") {
                    if isCurrent() { model.done() }
                }
            } else {
                ImportStepButton(title: String(localized: "Open history", comment: "Training import I3."),
                                 identifier: "import.openHistory") {
                    model.openHistory()
                }
                if let job, job.plans.done > 0 {
                    ImportSecondaryButton(title: String(localized: "Open plan", comment: "Training import I3."), identifier: "import.openPlan") {
                        model.openPlan()
                    }
                }
            }
        case .paused(.notAvailable)?:
            ImportStepButton(title: String(localized: "Done"), identifier: "import.done", systemImage: PillButton.Icon.confirm) {
                if isCurrent() { model.done() }
            }
            discardJob
        case .paused(.gated)? where model.gateAsksForStep:
            // The gate's sheet lives on the tab bar: close the cover so it can show; the import resumes once it's open.
            ImportStepButton(title: String(localized: "Continue in RYFT",
                                           comment: "Training import I8: close the import so the consent or invite step can show."),
                             identifier: "import.continueInApp") {
                model.finish(.close)
            }
            discardJob
        case .paused(.offline)?, .paused(.retrying)?, .paused(.gated)?, .paused(.held)?, .paused(.needsAttention)?, .paused(.needsConfirmation)?:
            // Done closes the result. A job that needs confirmation or attention waits for Try again.
            ImportStepButton(title: String(localized: "Done"), identifier: "import.done", systemImage: PillButton.Icon.confirm) {
                if isCurrent() { model.done() }
            }
            discardJob
        case .paused(.waitingForAccount)?:
            ImportStepButton(title: String(localized: "Done"), identifier: "import.done", systemImage: PillButton.Icon.confirm) {
                if isCurrent() { model.done() }
            }
        default:
            EmptyView()
        }
    }

    /// S2: a saved or paused job can always be discarded, after a confirmation: a text action under the primary.
    @ViewBuilder private var discardJob: some View {
        if allowsDiscard() {
            ImportDestructiveTextButton(title: Self.discardTitle, identifier: "import.discardJob") {
                if isCurrent(), allowsDiscard() { model.confirmsDiscardJob = true }
            }
        }
    }

    private static var discardTitle: String {
        String(localized: "Discard import", comment: "Training import S2: remove the saved import from this iPhone.")
    }
}

/// Step 6's words (ui.md §8.2, §11).
enum ImportResultText {
    /// The lead line's word for `phase` (c-23d); `hasRejected`: a finished job with refused items. Before a job, "Getting
    /// ready".
    static func lead(_ phase: ImportJobStatus.Phase?, hasRejected: Bool = false) -> String {
        switch phase {
        case nil, .preparing?:
            String(localized: "Getting ready", comment: "Training import I1.")
        case .uploading?:
            String(localized: "Importing…", comment: "Training import I2.")
        case .paused(.offline)?:
            String(localized: "Waiting for a connection", comment: "Training import: Profile → Data's row.")
        case .paused(.retrying)?, .paused(.gated)?, .paused(.held)?:
            String(localized: "Import paused", comment: "Training import: the upload waits (for a retry, for an answer in RYFT such as consent or an invite, or held with nothing to do); step 6's lead and the resume row.")
        case .paused(.notAvailable)?:
            String(localized: "Saved on this iPhone", comment: "Training import I9: importing isn't available for the account (403 import_not_enabled).")
        case .paused(.needsAttention)?:
            String(localized: "Some items weren't imported", comment: "Training import I4.")
        case .paused(.waitingForAccount)?, .paused(.needsConfirmation)?:
            String(localized: "Import needs attention", comment: "Training import: the resume row.")
        case .finished? where hasRejected:
            String(localized: "Some items weren't imported", comment: "Training import I4.")
        case .finished?:
            String(localized: "Done")
        }
    }

    /// What VoiceOver hears as step 6's phase changes from `old` to `job`'s: a finished job its result; another phase its
    /// lead line, when the line changes (a retry's next countdown, or a gate after a retry, both "Import paused", isn't
    /// news). nil: nothing to say (the job went, or nothing changed).
    static func announcement(from old: ImportJobStatus.Phase?, to job: ImportJobStatus?) -> String? {
        guard let job, job.phase != old else { return nil }
        if job.isFinished {
            return String(localized: "Import finished. \(sentence(job))", comment: "Training import, VoiceOver: the result as it arrives.")
        }
        let line = lead(job.phase)
        return line == lead(old) ? nil : line
    }

    /// "Imported 1 plan and 12 workouts · 3 sets skipped (no weight or reps)", and the I4 and nothing-new variants.
    static func sentence(_ job: ImportJobStatus) -> String {
        var parts: [String] = []
        if job.plansImported > 0 { parts.append(String(localized: "\(job.plansImported) plans", comment: "Training import: a count of plans.")) }
        if job.sessionsImported > 0 {
            parts.append(String(localized: "\(job.sessionsImported) workouts", comment: "Training import: a count of workouts."))
        }
        guard let first = parts.first else {
            if job.leftAsIs > 0 {
                return String(localized: "Nothing new: what's in the file is already in RYFT or stays as you changed it",
                              comment: "Training import I3: everything was already there or newer_on_server.")
            }
            return String(localized: "Nothing new: everything in the file was already in RYFT", comment: "Training import I3.")
        }
        let what = parts.count > 1
            ? String(localized: "\(first) and \(parts[1])", comment: "Training import: two counts, e.g. 1 plan and 12 workouts.")
            : first
        let failed = job.sessions.rejected + job.sessions.blocked
        if failed > 0 {
            return String(localized: "Imported \(what) · \(failed) workouts not imported",
                          comment: "Training import I4: the result, then how many workouts weren't imported. The first count is the one above, e.g. Imported 1 plan and 12 workouts · 3 workouts not imported.")
        }
        if job.skipped.skippedSets > 0 {
            return String(localized: "Imported \(what) · \(job.skipped.skippedSets)\u{00A0}sets skipped (no weight or reps)",
                          comment: "Training import I3: the result, then the sets that weren't imported. The first count is the one above, e.g. Imported 1 plan and 12 workouts · 3 sets skipped (no weight or reps).")
        }
        return String(localized: "Imported \(what)", comment: "Training import I3: the result, e.g. Imported 1 plan and 12 workouts.")
    }

    /// "Upper/Lower · 6 weeks".
    static func plan(_ plan: ImportPlanSummary) -> String {
        ([plan.name] + [plan.weeks.map { String(localized: "\($0)\u{00A0}weeks") }].compactMap { $0 }).joined(separator: " · ")
    }

    /// A gate's hold no step answers, by its cause (`SyncIdleState.PauseCause`, as Sync details names it): RYFT's
    /// confirmation of the consent given here, or the policy in force. Otherwise nothing is named (nil).
    static func gatedWaiting(_ cause: SyncIdleState.PauseCause) -> String? {
        switch cause {
        case .confirmation:
            return String(localized: "It continues by itself once RYFT confirms your consent. Nothing to do here.",
                          comment: "Training import: held at a gate with no step to take: consent given here, RYFT's confirmation still out.")
        case .policy:
            return String(localized: "It continues by itself once the privacy policy has loaded. Nothing to do here.",
                          comment: "Training import: held with no step to take until the privacy policy in force is known.")
        case .other: return nil
        }
    }

    /// What "kept on this iPhone" means (privacy S2): how long, and what removes it.
    static var keptLimits: String {
        String(localized: "Kept on this iPhone for up to 30\u{00A0}days. Signing out or deleting your account removes it.",
               comment: "Training import: the limits of a saved import (TrainImportUploader.retention, the sign-out wipe).")
    }

    /// "67 percent, 8 of 12 workouts".
    static func progressValue(_ job: ImportJobStatus) -> String {
        let percent = Int((job.progress * 100).rounded(Rounding.rule))
        let workouts = String(localized: "\(job.sessions.done) of \(job.sessions.total) workouts", comment: "Training import I2: progress.")
        return String(localized: "\(percent)\u{00A0}percent, \(workouts)", comment: "Training import, VoiceOver: the progress value.")
    }

    /// A refused item's reason in plain words.
    static func reason(_ item: ImportItemSummary) -> String { ImportRejectionText.reason(item) }
}

#if DEBUG
#Preview("Step 6 · getting ready") {
    NavigationStack { ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(nil))) }
        .previewEnvironment()
}

#Preview("Step 6 · uploading 8 of 12 · AX3") {
    NavigationStack { ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(MockTrainImport.uploading))) }
        .previewEnvironment()
        .environment(\.dynamicTypeSize, .accessibility3)
}

#Preview("Step 6 · done") {
    NavigationStack { ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(MockTrainImport.done))) }
        .previewEnvironment()
}

#Preview("Step 6 · done · AX3") {
    NavigationStack { ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(MockTrainImport.done))) }
        .previewEnvironment()
        .environment(\.dynamicTypeSize, .accessibility3)
}

#Preview("Step 6 · partly done") {
    NavigationStack {
        ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(MockTrainImport.partlyDone)))
    }
    .previewEnvironment()
}

#Preview("Step 6 · paused, retry in 30 s") {
    NavigationStack { ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(MockTrainImport.retrying))) }
        .previewEnvironment()
}

#Preview("Step 6 · offline") {
    NavigationStack { ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(MockTrainImport.offline))) }
        .previewEnvironment()
}

#Preview("Step 6 · saved on this iPhone") {
    NavigationStack {
        ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(MockTrainImport.savedOnPhone)))
    }
    .previewEnvironment()
}

#Preview("Step 6 · not available · AX5") {
    NavigationStack {
        ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(MockTrainImport.savedOnPhone)))
    }
    .previewEnvironment()
    .environment(\.dynamicTypeSize, .accessibility5)
}

#Preview("Step 6 · left as it is") {
    NavigationStack { ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(MockTrainImport.leftAsIsDone))) }
        .previewEnvironment()
}

#Preview("Step 6 · the plan left as it is") {
    NavigationStack { ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(MockTrainImport.planLeftAsIsDone))) }
        .previewEnvironment()
}

#Preview("Step 6 · left as it is · AX5") {
    NavigationStack { ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(MockTrainImport.leftAsIsDone))) }
        .previewEnvironment()
        .environment(\.dynamicTypeSize, .accessibility5)
}

#Preview("Step 6 · rejected by reason") {
    NavigationStack { ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(MockTrainImport.mixedRejections))) }
        .previewEnvironment()
}

#Preview("Step 6 · rejected by reason · AX5") {
    NavigationStack { ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(MockTrainImport.mixedRejections))) }
        .previewEnvironment()
        .environment(\.dynamicTypeSize, .accessibility5)
}

#Preview("Step 6 · waiting for consent") {
    NavigationStack {
        ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(
            MockTrainImport.status(.paused(.gated(.gate(.consentRequired)))))))
    }
    .previewEnvironment()
}

#Preview("Step 6 · waiting for RYFT's confirmation") {
    NavigationStack {
        ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(
            MockTrainImport.status(.paused(.gated(.gate(.consentRequired))))), pendingGate: .some(nil),
                                                    agreementUnsettled: true))
    }
    .previewEnvironment()
}

#Preview("Step 6 · waiting for the privacy policy") {
    NavigationStack {
        ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(
            MockTrainImport.status(.paused(.gated(.policyUnknown)))), pendingGate: .some(nil)))
    }
    .previewEnvironment()
}

#Preview("Step 6 · held") {
    NavigationStack { ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(
        MockTrainImport.status(.paused(.held))))) }
        .previewEnvironment()
}

#Preview("Step 6 · needs attention") {
    NavigationStack { ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(
        MockTrainImport.status(.paused(.needsAttention), rejected: 3)))) }
        .previewEnvironment()
}

#Preview("Step 6 · signed out mid-upload") {
    NavigationStack {
        ImportResultView(model: ImportMockData.flow(.result, uploader: ImportMockData.uploader(
            MockTrainImport.status(.paused(.waitingForAccount)))))
    }
    .previewEnvironment()
}
#endif
