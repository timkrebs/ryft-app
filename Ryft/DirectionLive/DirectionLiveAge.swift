import SwiftUI

/// Translates the shared Age reader's presentation to the Direction frame's plain inputs.
struct DirectionLiveAge: ViewModifier {
    @Environment(AppState.self) private var state
    @Environment(ScreenModels.self) private var screens
    @Environment(\.locale) private var locale
    @State private var showsMethod = false

    private var model: RyftAgeViewModel { screens.insights.age }

    private struct LoadKey: Equatable {
        let basis: RyftAgeViewModel.Basis
        let enabled: Bool
        let online: Bool
        let retry: Int
    }

    private struct SyncKey: Equatable {
        let syncedTo: Date?
    }

    func body(content: Content) -> some View {
        let syncedTo = screens.homeSync.lastSync
        let entry = Self.entry(model, enabled: state.env.ageEnabled, syncedTo: syncedTo, locale: locale)
        let opensBirthYear = state.opensProfileAtBirthYear
        let visible = state.selectedTab == .insights
        let retryDeadline = visible ? model.retryDeadline : nil
        let task = visible ? LoadKey(basis: model.currentBasis, enabled: state.env.ageEnabled,
                                     online: state.env.connectivity.isOnline, retry: model.retryRevision) : nil
        // On its own: a history sync moves it every few seconds, which must not cancel a read that is out.
        let synced = visible ? SyncKey(syncedTo: syncedTo) : nil
        content
            .environment(\.directionLiveAge, DirectionAgeEntry(visibility: entry.visibility, page: entry.page,
                                                               openMethod: { showsMethod = true },
                                                               openBirthYear: { state.openProfile(editBirthYear: true) },
                                                               retry: { model.retry() }))
            // Only the birth-year jump picks Profile's entry; otherwise the entry set outside (a link, a test) stands.
            .transformEnvironment(\.directionProfileEntry) { entry in
                if opensBirthYear { entry = .path([.body]) }
            }
            .task(id: task) {
                if task != nil { await model.load(syncedTo: syncedTo, retriesQuietly: true) }
            }
            .task(id: synced) {
                if let synced { await model.loadAfterSync(synced.syncedTo) }
            }
            .task(id: retryDeadline) {
                if let retryDeadline { await model.waitToRetry(at: retryDeadline) }
            }
            .onChange(of: model.currentBasis) { showsMethod = false }
            .onChange(of: entry.visibility) {
                if entry.visibility != .available { showsMethod = false }
            }
            .sheet(isPresented: $showsMethod) {
                AgeMethodSheet(presentation: model.presentation).presentedRoot()
            }
    }

    static func entry(_ model: RyftAgeViewModel, enabled: Bool, syncedTo: Date? = nil, locale: Locale) -> DirectionAgeEntry {
        guard enabled else { return DirectionAgeEntry(visibility: .comingSoon, page: nil) }
        let page: DirectionAgePage
        switch model.entryAvailability {
        case .hidden: return DirectionAgeEntry(visibility: .hidden, page: nil)
        case .loading: page = .loading(.liveUpdating(syncedTo: syncedTo))
        case .failed(let requestID): page = .failed(requestID: requestID)
        case .ready:
            guard let presentation = model.presentation else { return DirectionAgeEntry(visibility: .hidden, page: nil) }
            page = Self.page(presentation, locale: locale)
        }
        return DirectionAgeEntry(visibility: .available, page: page)
    }

    static func page(_ presentation: RyftAgePresentation, locale: Locale) -> DirectionAgePage {
        let copy = RyftAgeCopy(locale: locale)
        let stale = presentation.isStale ? copy.lastUpdated(presentation.updatedAt) : nil
        switch presentation.content {
        case .birthYear:
            return .locked(title: copy.localized("Add your birth year"),
                           detail: copy.localized("RYFT Age compares your habits with what is typical, in years. It is for adults."), progress: nil,
                           button: copy.localized("Add birth year"), stale: stale)
        case .collecting(let progress):
            return .locked(title: copy.localized("Not enough data yet"),
                           detail: progress.map { [copy.weeks($0), copy.collecting($0, explainsRange: true)].joined(separator: "\n") },
                           progress: progress.map { RyftAgeCopy.progress($0.validWeeks, toward: $0.weeksForPreliminary) },
                           button: nil, stale: stale)
        case .reading(let reading):
            let rows = presentation.answer.components.compactMap { component in factor(component, copy: copy) }
            let day = (reading.window?.to ?? reading.heldWeek?.weekEnd)
                .flatMap { DayFormat.date(from: $0, calendar: DirectionDetailFormat.utcCalendar) }
            let data = DirectionAgeData(day: day, age: reading.age, delta: reading.delta, calendarAge: reading.calendarAge,
                                        interval: reading.interval.low...reading.interval.high, components: rows.map(\.0))
            let qualifiers = copy.qualifiers(preliminary: presentation.isPreliminary, confidence: reading.confidence)
            let notes = qualifiers + (presentation.answer.floorApplied ? [copy.floor()] : [])
            return .reading(data, DirectionAgeCopy(delta: DirectionRyftAge.comparison(reading.delta, locale: locale),
                                                  spoken: copy.spokenReading(reading), qualifier: notes.isEmpty ? nil : notes.joined(separator: " · "),
                                                  stale: stale,
                                                  spokenRange: ([copy.range(reading.interval, includesUnit: true)]
                                                      + (notes.isEmpty ? [copy.confidence(reading.confidence)] : notes)).joined(separator: ". "),
                                                  factors: rows.map(\.1)))
        }
    }

    private static func factor(_ component: RyftAgeComponent, copy: RyftAgeCopy) -> (DirectionAgeData.Component, DirectionAgeCopy.Factor)? {
        guard let input = DirectionAgeData.Component.Input(rawValue: component.input.rawValue),
              let state = DirectionAgeData.Component.State(rawValue: component.state.rawValue),
              let row = copy.inputRow(component) else { return nil }
        let data = DirectionAgeData.Component(input: input, value: component.value, unit: component.unit, years: component.years, state: state)
        let expectedUnit: String = switch input {
        case .restingHeartRate: "bpm"
        case .steps: "steps_per_day"
        case .sleep, .sleepRegularity: "min"
        case .heartZones: "min_per_week"
        case .cardioFitness: "ml_kg_min"
        }
        let value = component.unit == expectedUnit ? component.value.flatMap { copy.value($0, for: component.input) } : nil
        let subtitle = switch state {
        case .missing: row.value
        case .limited: [value, row.note].compactMap { $0 }.joined(separator: " · ")
        case .ok: row.kind == .estimated ? [value, row.note].compactMap { $0 }.joined(separator: " · ") : value
        }
        return (data, .init(subtitle: subtitle, spoken: component.unit == expectedUnit || state == .missing ? row.spoken : nil,
                            notCounted: state == .missing ? row.contribution : nil))
    }
}
