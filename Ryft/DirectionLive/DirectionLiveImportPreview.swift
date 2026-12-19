import SwiftUI

extension DirectionImportAdapter {
    func session(_ preview: ImportSessionPreview, close: @escaping () -> Void) -> DirectionImportSessionDetail {
        var names = (model.mapping?.exercises ?? [:]).mapValues(\.name)
        for exercise in model.build?.customExercises ?? [] { names[exercise.id] = exercise.name }
        let movements = (preview.session?.exercises ?? []).map { exercise in
            DirectionImportSessionDetail.Movement(id: exercise.id, name: names[exercise.exerciseId] ?? "",
                                            count: wording("\(exercise.sets.count) sets"), sets: exercise.sets.map { SetText.short($0, locale: locale) })
        }
        let count = preview.skippedSetCount
        let skipped = count > 0 ? (wording("\(count)\u{00A0}sets skipped"), wording("Skipped · no weight or reps")) : nil
        return DirectionImportSessionDetail(title: ImportPreviewText.dayAndTitle(preview, zone: model.deps.zone, locale: locale),
                                      movements: movements, clockNote: preview.clockChange.map { String(localized: $0.message) },
                                      skipped: skipped, close: close)
    }

    @ViewBuilder func preview(inspect: @escaping (ImportSessionPreview) -> Void) -> some View {
        switch model.buildState {
        case .building: DirectionImportStyle.note(wording("Loading…"))
        case .failed:
            DirectionImportStyle.note(wording("RYFT couldn't prepare the preview."))
            DirectionImportStyle.secondary(wording("Try again")) {
                Task { if current { await model.prepareBuild() } }
            }
        case .ready:
            if let build = model.build, let totals = model.totals {
                preview(build, totals, inspect: inspect)
            }
        }
    }

    private func preview(_ build: ImportBuild, _ totals: ImportTotals, inspect: @escaping (ImportSessionPreview) -> Void) -> some View {
        let plans = build.plans.filter { $0.willBeSent || $0.state == .cannotImport(.noExercises) }.map { planInput($0, zone: build.zone) }
        let workouts = build.sessions.filter { $0.verdict.isToggleable || $0.verdict == .alreadyImported }
            .sorted { $0.startedAt > $1.startedAt }.map { workout($0, zone: build.zone, inspect: inspect) }
        var notes: [String] = []
        if model.isAlreadyImported {
            notes.append(wording("This file is already in RYFT. Nothing new to import."))
        } else if totals.isNothing {
            notes.append(wording("Nothing to import"))
            notes.append(wording("All workouts are skipped or already imported."))
        }
        if !model.isAlreadyImported, !model.uploadsAvailable {
            notes.append(wording("Uploads aren't available yet."))
            notes.append(ImportResultText.keptLimits)
        }
        if !workouts.isEmpty, !build.duplicatesChecked {
            notes.append(wording("You're offline, so RYFT couldn't check for duplicates yet."))
            notes.append(wording("""
                It checks again before uploading. Workouts that look like ones you already logged are skipped and listed on \
                the result screen, where you can import them anyway.
                """))
        }
        if totals.clockChanges > 0 {
            notes.append(wording("""
                \(totals.clockChanges) workouts fall on a clock change. RYFT used the next valid time for a time that didn't \
                exist and the first for one that occurred twice.
                """))
        }
        if totals.inFuture > 0 { notes.append(wording("\(totals.inFuture) workouts in the future left out")) }
        if totals.outsideRange > 0 { notes.append(wording("\(totals.outsideRange) workouts are outside your chosen range")) }
        let review = workouts.contains(where: \.duplicate) ? (wording("Review"), wording("Show all")) : nil
        return DirectionImportPreview(
            historyTitle: wording("Workout history"),
            showAll: wording("Show all"),
            notice: wording("""
                Imported workouts count towards strain on their days, so past strain can change once. You won't get record \
                notifications for them. RYFT sends only what's listed here. The file stays on your iPhone.
                """),
            plans: plans, workouts: workouts, notices: notes, duplicateFilter: review)
    }

    private func planInput(_ preview: ImportPlanPreview, zone: TimeZone) -> DirectionImportPreview.PlanInput {
        var notes: [String] = []
        if preview.willBeSent, model.planName(preview).trimmingCharacters(in: .whitespaces).isEmpty {
            notes.append(wording("Give the plan a name."))
        }
        if preview.state == .cannotImport(.noExercises) { notes.append(wording("The plan has no exercises left.")) }
        let skipped = preview.skippedExerciseNames
        if !skipped.isEmpty { notes.append(String(localized: "Not imported (\(skipped.count)): \(skipped.joined(separator: ", "))")) }
        var exercises: [DirectionImportPreview.ExerciseRow] = []
        for day in preview.plan?.days ?? [] {
            for exercise in day.exercises.sorted(by: { $0.position < $1.position }) {
                let last = preview.lastTime[exercise.id]
                let target = last == nil ? exercise.targetText
                    : Fmt.prescription(sets: exercise.sets, repsMin: exercise.repsMin, repsMax: exercise.repsMax)
                exercises.append(.init(id: exercise.id, day: day.name, name: exercise.exercise.name,
                                       detail: last.map { ImportPreviewSummary.lastTime($0, zone: zone) } ?? target, target: target))
            }
        }
        let name = Binding(get: { model.planName(preview) }, set: { model.setPlanName($0, for: preview) })
        return .init(id: preview.id, name: name, prompt: wording("Name this plan"), exercises: exercises, notes: notes)
    }

    private func workout(_ session: ImportSessionPreview, zone: TimeZone,
                         inspect: @escaping (ImportSessionPreview) -> Void) -> DirectionImportPreview.SessionRow {
        let included = Binding(get: { model.included.contains(session.id) }, set: { model.setIncluded(session.id, $0) })
        let duplicate = if case .duplicate = session.verdict { true } else { false }
        // Format dates and counts only for rows the lazy stack actually displays.
        return .init(id: session.id, index: session.index, labels: {
            (ImportPreviewText.dayAndTitle(session, zone: zone, locale: locale), workoutDetail(session, duplicate: duplicate))
        }, included: session.verdict.isToggleable ? included : nil, duplicate: duplicate, inspect: { if current { inspect(session) } })
    }

    private func workoutDetail(_ session: ImportSessionPreview, duplicate: Bool) -> String {
        var details: [String] = []
        if duplicate {
            details.append(wording("Looks like a session you already logged"))
            if model.included.contains(session.id) { details.append(wording("Will be imported next to your own session.")) }
        } else {
            details.append(wording("\(session.exerciseCount) exercises"))
            details.append(wording("\(session.setCount)\u{00A0}sets"))
        }
        if session.verdict == .alreadyImported { details.append(wording("Already imported")) }
        if session.skippedSetCount > 0 { details.append(wording("\(session.skippedSetCount)\u{00A0}sets skipped")) }
        if session.clockChange != nil { details.append(wording("Clock change")) }
        return details.joined(separator: " · ")
    }

    @ViewBuilder var result: some View {
        if state == .fallback {
            Card {
                VStack(alignment: .leading, spacing: ImportLayout.blockSpacing) {
                    ImportResultStatus(model: model, isCurrent: { current && state == .fallback })
                    ImportResultButtons(model: model, allowsDiscard: { model.canDiscardSavedJob }, isCurrent: { current && state == .fallback })
                }
            }
            .environment(\.designRyft, false)
            .environment(\.glassEnabled, false)
        } else if let job = model.job, state == .done {
            finished(job)
        } else {
            let job = model.job
            DirectionImportResult(
                progressTitle: wording("Import progress"),
                progressNote: wording("You can close this. The import continues while RYFT is open and picks up where it stopped."),
                recalculate: wording("Past strain on these days is being recalculated. It may take a minute to show."),
                duplicateAction: wording("Import these too"),
                progress: .init(fraction: job?.progress ?? 0, summary: progressText(job),
                                spoken: job.map(ImportResultText.progressValue) ?? progressText(job)))
        }
    }

    private func progressText(_ job: ImportJobStatus?) -> String {
        var parts: [String] = []
        if let job, job.phase == .uploading {
            if job.sessions.total > 0 { parts.append(wording("\(job.sessions.done) of \(job.sessions.total) workouts")) }
            if job.plans.total > 0, job.plans.pending == 0 { parts.append(wording("Plan: done")) }
        } else if let pending = job?.exercises.pending, pending > 0 {
            parts.append(wording("Creating \(pending) custom exercises…"))
        }
        return parts.isEmpty ? wording("Preparing your import…") : parts.joined(separator: " · ")
    }

    private func finished(_ job: ImportJobStatus) -> DirectionImportResult {
        var counts: [DirectionImportResult.Count] = [
            .init(title: wording("Workouts imported"), value: String(job.sessionsImported)),
            .init(title: wording("Plans imported"), value: String(job.plansImported),
                  hint: wording("Open plan"), action: job.plans.done > 0 ? { if current, state == .done { model.openPlan() } } : nil),
            .init(title: wording("Already in RYFT"), value: String(job.skipped.alreadyImported)),
        ]
        if job.leftAsIs > 0 {
            counts.append(.init(title: wording("Left as it is in RYFT"), value: String(job.leftAsIs),
                                detail: wording("You changed these in RYFT, so your version stays.")))
        }
        counts.append(.init(title: wording("Sets skipped"), value: String(job.skipped.skippedSets),
                            detail: job.skipped.skippedSets > 0 ? wording("No weight or reps.") : nil))
        let duplicates = job.duplicatesFound
        let message = duplicates.isEmpty ? nil : wording("\(duplicates.count) workouts looked like ones you already logged and were skipped")
        let received = model.waitingFileName().map { _ in
            DirectionImportAction(title: wording("Open the file you just received"), identifier: "import.received") {
                Task { if current, state == .done { await model.openReceivedFile() } }
            }
        }
        return DirectionImportResult(
            progressTitle: wording("Import progress"),
            progressNote: wording("You can close this. The import continues while RYFT is open and picks up where it stopped."),
            recalculate: wording("Past strain on these days is being recalculated. It may take a minute to show."),
            duplicateAction: wording("Import these too"),
            counts: counts, recalculating: job.sessionsImported > 0, duplicates: message,
            duplicateNames: duplicates.map { item in
                let date = item.date.map { $0.formatted(Date.FormatStyle(locale: locale, timeZone: model.deps.zone).day().month(.abbreviated).year()) }
                return [item.title, date].compactMap { $0 }.joined(separator: " · ")
            },
            importDuplicates: {
                Task { if current, state == .done { await model.importDuplicatesFound() } }
            }, received: received)
    }
}
