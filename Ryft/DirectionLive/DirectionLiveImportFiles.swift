import SwiftUI

extension DirectionImportAdapter {
    var pick: DirectionImportPick {
        var problems = model.pickProblems.compactMap { file -> DirectionImportPick.Problem? in
            guard let message = file.problem?.message(name: file.name) else { return nil }
            return .init(message: [message.text, message.caption].compactMap { $0 }.joined(separator: " "),
                         retry: message.retry, identifier: "import.problem")
        }
        if model.tooManyFiles {
            problems.append(.init(message: wording("Choose up to 6 files at a time."), retry: wording("Choose files"), identifier: "import.tooMany"))
        }
        return DirectionImportPick(
            headline: wording("Import a plan and your workout history"),
            description: wording("""
                Choose the CSV files exported from Alpha Progression: the plans file, the workouts file, or both. The file \
                is read on your iPhone and is never uploaded. Only the workouts and plans you confirm are sent, and each \
                imported workout is stored with the name of the app the file came from.
                """),
            plansTitle: wording("Plans file"),
            workoutsTitle: wording("Workouts file"),
            instruction: wording("Save the files from the other app to Files, then choose them here."),
            reading: model.isReading ? model.files.map(\.name) : [], problems: problems, choose: pickFiles)
    }

    var detected: some View {
        let detection = model.detection
        let zone = model.deps.zone
        let supported = detection.state == .detected || detection.state == .mixedApps
        let summary = supported ? detection.summary.map { summary in
            DirectionImportDetectedData.Summary(
                source: wording("Alpha Progression export"), plans: ImportSummaryText.plans(summary),
                workouts: workoutRange(summary), spoken: ImportSummaryText.sentence(summary, zone: zone))
        } : nil
        var unsupported: String?
        var caption: String?
        var notices: [String] = []
        var addTitle: String?
        var list = detection.showsFileList
        switch detection.state {
        case .reading: list = true
        case .nothingInFile:
            notices.append(wording("The file is valid but has no plan and no workouts."))
            list = true
        case let .notSupported(name):
            let message = ImportFileProblem.notSupported.message(name: name)
            unsupported = message.text
            caption = message.caption
            list = model.files.count > 1
        case let .failed(problem, name):
            let message = problem.message(name: name)
            notices += [message.text, message.caption].compactMap { $0 }
        case .mixedApps, .detected:
            if detection.state == .mixedApps { notices.append(wording("These files come from different apps. Import one at a time.")) }
            if detection.isWeak {
                notices.append(wording("RYFT only partly recognised this file. Some lines weren't recognised; the rest is imported."))
            }
            if detection.isPlanOnly {
                notices.append(wording("No workouts file. Add it if you also want your workout history."))
                addTitle = wording("Add workouts file")
            } else if detection.isWorkoutsOnly {
                notices.append(wording("No plan file. Your workouts import as standalone sessions."))
                addTitle = wording("Add plan file")
            }
        }
        if model.tooManyFiles { notices.append(wording("Choose up to 6 files at a time.")) }
        let zoneNote = supported && detection.hasWorkouts ? String(
            localized: "The file has no time zone. RYFT keeps its times as written and applies this iPhone's time zone, \(zone.identifier).") : nil
        return DirectionImportDetected(
            filesTitle: wording("Files"),
            addFile: wording("Add another file"),
            removeFile: wording("Remove file"),
            summary: summary, unsupported: unsupported, caption: caption,
            files: list ? model.files.map(fileRow) : [], reading: model.isReading, notices: notices, addTitle: addTitle,
            zone: zoneNote, choose: pickFiles, remove: { if current, !model.isReading { model.removeFile($0) } }) {
            if supported, detection.hasWarnings {
                ImportWarningsList(detection: detection, isExpanded: Bindable(model).showsWarnings)
            }
        }
    }

    private func workoutRange(_ summary: ImportSummary) -> String? {
        guard summary.workouts > 0 else { return nil }
        let count = wording("\(summary.workouts) workouts")
        guard let first = summary.firstDay, let last = summary.lastDay else { return count }
        let range = ImportDateText.range(first, last, zone: model.deps.zone, locale: locale)
        return wording("\(count) from \(range)")
    }

    private func fileRow(_ file: ImportPickedFile) -> DirectionImportDetectedData.File {
        var detail = file.rowDetail
        if let bundle = file.bundle, bundle.sessions.isEmpty, let parts = ImportSummaryText.planParts(ImportSummary(bundle)) {
            detail = parts.prefix(2).joined(separator: " · ")
        }
        return .init(id: file.id, name: file.name, detail: detail)
    }

    @ViewBuilder var choose: some View {
        if let bundle = model.detection.bundle, let selection = model.selection, selection.plans.count == bundle.plans.count {
            let active = selection.importedPlans
            let only = bundle.plans.count == 1 ? active.first : nil
            let menu = !active.isEmpty && only == nil
            let noPlan = wording("No plan")
            let options = [DirectionImportAction(title: noPlan, identifier: "none", perform: { model.selection?.setActive(nil) })]
                + active.map { index in
                    DirectionImportAction(title: bundle.plans[index].name, identifier: String(index), perform: { model.selection?.setActive(index) })
                }
            DirectionImportChoose(
                plansTitle: wording("Plans"),
                historyTitle: wording("Workout history"),
                historyNote: wording("Imported workouts count towards strain on their days. Past strain can change once."),
                plans: bundle.plans.enumerated().map { planRow($0.offset, $0.element, selection.plans[$0.offset]) },
                active: only.map { index in
                    Binding(get: { model.selection?.activePlan == index }, set: { model.selection?.setActive($0 ? index : nil) })
                },
                activeTitle: menu ? wording("Active plan") : wording("Make this my active plan"),
                activeDetail: activeHelp(on: selection.activePlan != nil), activeOptions: options,
                current: menu ? (selection.activePlan.map { bundle.plans[$0].name } ?? noPlan) : nil,
                history: bundle.sessions.isEmpty ? nil : Binding(get: { model.selection?.includesHistory == true },
                                                                set: { model.selection?.includesHistory = $0 }),
                counts: rangeText(selection, bundle),
                ranges: ImportSelection.RangePreset.allCases.map { preset in
                    .init(title: preset.title, selected: selection.preset == preset, custom: preset == .custom,
                          select: { model.selection?.preset = preset })
                }) { index in
                    let plan = bundle.plans[index]
                    GroupedRow.toggle(Text(verbatim: plan.name), detail: Text(verbatim: ImportChooseText.planSubtitle(plan, includeName: false)),
                                      identifier: "import.plan.\(index)", isOn: .constant(false)).disabled(true)
                    ImportCardNote(systemImage: "exclamationmark.circle",
                                   text: wording("This plan has \(plan.days.count)\u{00A0}days. RYFT plans have at most 7."), attention: true)
                } dates: {
                    if selection.preset == .custom { dates(bundle, selection) }
                }
        }
    }

    private func planRow(_ index: Int, _ plan: ImportedPlan, _ choice: ImportSelection.PlanChoice) -> DirectionImportChooseData.PlanRow {
        var row = DirectionImportChooseData.PlanRow(
            id: index, title: plan.name, detail: ImportChooseText.planSubtitle(plan, includeName: false),
            isOn: Binding(get: {
                guard let plans = model.selection?.plans, plans.indices.contains(index) else { return false }
                return plans[index].isOn
            }, set: { model.selection?.setPlan(index, on: $0) }), enabled: choice.state.canImport)
        switch choice.state {
        case .importable: break
        case .tooManyDays: row.tooLong = true
        case .alreadyInRYFT(replace: false):
            row.note = wording("Already in RYFT")
            row.replace = .init(title: wording("Replace with the file's version"), identifier: "import.replace.\(index)") {
                model.selection?.replaceExisting(index)
            }
        case .alreadyInRYFT(replace: true): row.note = wording("This replaces your copy, including edits.")
        }
        return row
    }

    private func activeHelp(on: Bool) -> String? {
        var parts: [String] = []
        if model.currentPlanIsPaused {
            parts.append(wording("Your current plan is paused. Making this one active replaces it."))
        } else if on, model.hasEnrollment, let name = model.currentPlanName {
            let week = model.currentWeek ?? 1
            parts.append(wording("This replaces your current plan, “\(name)”, which is in week \(week). It stays in My Plans and you can switch back."))
        } else if !on {
            parts.append(wording("You can change this later in Plans."))
        }
        if on { parts.append(wording("Starts today, at week 1.")) }
        return parts.joined(separator: " ")
    }

    private func rangeText(_ selection: ImportSelection, _ bundle: ImportBundle) -> String {
        let zone = model.deps.zone
        let sessions = selection.includesHistory ? selection.sessions(in: bundle, today: model.today, zone: zone)
            : bundle.sessions.filter { $0.start.date <= model.today }
        guard let first = sessions.map(\.start.date).min(), let last = sessions.map(\.start.date).max() else {
            return wording("0 workouts in this range")
        }
        let count = DirectionDetailFormat.integer(sessions.count, locale: locale)
        let range = ImportDateText.range(first, last, zone: zone, locale: locale)
        return wording("\(count) from \(range)")
    }

    @ViewBuilder private func dates(_ bundle: ImportBundle, _ selection: ImportSelection) -> some View {
        if let first = bundle.sessions.map(\.start.date).min(), let last = bundle.sessions.map(\.start.date).max() {
            let zone = model.deps.zone
            let limits = first.date(in: zone)...max(first, min(last, model.today)).date(in: zone)
            DatePicker(selection: dateBinding(\.from, selection), in: limits, displayedComponents: .date) { Text("From") }
                .environment(\.timeZone, zone).padding()
            DatePicker(selection: dateBinding(\.to, selection), in: limits, displayedComponents: .date) { Text("Until") }
                .environment(\.timeZone, zone).padding()
        }
    }

    private func dateBinding(_ path: WritableKeyPath<ImportSelection, LocalDate>, _ selection: ImportSelection) -> Binding<Date> {
        let zone = model.deps.zone
        return Binding(get: { selection[keyPath: path].date(in: zone) }, set: {
            if let date = LocalDate($0, in: zone) { model.selection?[keyPath: path] = date }
        })
    }
}
