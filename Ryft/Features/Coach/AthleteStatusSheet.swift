// The status sheet (design-spec §2, artboard `coach/status-sheet`): opened only from the brief card's status control. Five
// rows in the user's own words, an optional last day, one Save. From is the account day confirmed in the sheet; a `PUT`
// of the same status from that day joins the running period. The status word is shown here and never on the card behind
// it (D12).
import Combine
import SwiftUI
import UIKit

struct AthleteStatusSheet: View {
    @Bindable var model: AthleteStatusSheetModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.designRyft) private var designRyft
    @State private var clockChanges = 0

    /// The rows, in the spec's order.
    private static let options: [StatusInput] = [.normal, .sick, .injured, .travelling, .onBreak]

    private var bundle: Bundle { model.bundle }
    private var locale: Locale { model.locale }

    var body: some View {
        // t5 is in the Ryft light system (PR 4a): its shared chrome takes the light look wherever it is presented.
        if designRyft { ryftBody.environment(\.ryftScope, true) } else { existingBody }
    }

    private var ryftBody: some View {
        existingBody.ryftTodaySheet(description: Text(verbatim: statusDescription), descriptionGap: 14)
    }

    private var existingBody: some View {
        SheetFrame(Text(verbatim: title), closeLabel: Text(verbatim: closeTitle)) {
            PillButton(Text(verbatim: saveTitle), size: .compact, systemImage: PillButton.Icon.confirm, busy: model.saving) {
                await save()
            }
            .disabled(!model.canSave)
            .accessibilityIdentifier("status.save")
        } pinned: {
            notice
        } content: {
            VStack(alignment: .leading, spacing: Theme.Metrics.sectionSpacing) {
                readNotice
                if let now = model.nowLine { nowBlock(now) }
                statusCard
                if model.showsWhen {
                    whenCard.transition(.opacity)
                }
                footnote
            }
            .animation(Theme.Motion.respecting(reduceMotion), value: model.showsWhen)
            .disabled(model.saving)
        }
        .closeDisabled(model.saving)
        .closeIdentifier("status.close")
        .interactiveDismissDisabled(model.saving)
        .presentationDetents([.large])
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("status.sheet")
        .task { await model.load() }
        .task(id: clockChanges) {
            await model.waitForDayChange()
            if !Task.isCancelled, model.dayChanged { dismiss() }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            clockChanges += 1
        }
        .onChange(of: model.calendar.timeZone) { _, _ in clockChanges += 1 }
        .onChange(of: model.announcement) { _, announcement in
            guard let announcement else { return }
            AccessibilityNotification.Announcement(announcement).post()
            dismiss()
        }
    }

    // MARK: blocks

    @ViewBuilder private var readNotice: some View {
        switch model.readState {
        case .loading:
            InlineMessage(message: String(localized: "status.read.loading", defaultValue: "Reading your current status…",
                                          bundle: bundle, locale: locale,
                                          comment: "Status sheet: RYFT is reading the current status and Save waits."),
                          systemImage: "arrow.trianglehead.clockwise", identifier: "status.read.loading")
        case .unavailable:
            InlineMessage(message: String(localized: "status.read.failed",
                                          defaultValue: "RYFT couldn't read your current status, so it can't be changed yet.",
                                          bundle: bundle, locale: locale,
                                          comment: "Status sheet: the current status is unavailable and Save waits. Followed by Try again when online."),
                          systemImage: "exclamationmark.circle",
                          retry: model.isOffline ? nil : { await model.load(userInitiated: true) },
                          identifier: "status.read.failed")
        case .available:
            EmptyView()
        }
    }

    /// "Now" then "Travelling · until Sat 14 Dec".
    @ViewBuilder private func nowBlock(_ line: String) -> some View {
        if designRyft {
            ryftNowBlock(line)
        } else {
            existingNowBlock(line)
        }
    }

    /// The Ryft light system (type.md → Which style): the label Utility Caps 11 `muted`, the status Body 15 `ink`.
    private func ryftNowBlock(_ line: String) -> some View {
        VStack(alignment: .leading, spacing: Theme.Ryft.space(1)) {
            Text(verbatim: String(localized: "status.now.label", defaultValue: "Now", bundle: bundle, locale: locale,
                                  comment: "Status sheet: the label above the status that is set today."))
                .ryftType(.utilityCaps)
                .foregroundStyle(Theme.Ryft.muted)
            Text(verbatim: line)
                .ryftType(.body)
                .foregroundStyle(Theme.Ryft.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("status.now")
    }

    private func existingNowBlock(_ line: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: String(localized: "status.now.label", defaultValue: "Now", bundle: bundle, locale: locale,
                                  comment: "Status sheet: the label above the status that is set today."))
                .font(.ryft(.label))
                .foregroundStyle(Theme.textSecondary)
            Text(verbatim: line)
                .font(.ryft(.callout))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("status.now")
    }

    private func statusIcon(_ option: StatusInput) -> String {
        switch option {
        case .normal: "checkmark.circle"
        case .sick: "heart"
        case .injured: "bolt"
        case .travelling: "flag"
        case .onBreak: "bed.double"
        }
    }

    @ViewBuilder private var statusCard: some View {
        if designRyft { ryftStatusCard } else { existingStatusCard }
    }

    private var ryftStatusCard: some View {
        GroupedCard {
            ForEach(Self.options, id: \.self) { option in
                GroupedRow.select(Text(verbatim: AthleteStatusWords.name(option, locale: locale)),
                                  detail: option == .normal ? model.normalDetail.map { Text(verbatim: $0) } : nil,
                                  icon: statusIcon(option), isSelected: model.selection == option,
                                  identifier: "status.option.\(option.rawValue)") {
                    model.select(option)
                }
            }
        }
    }

    private var existingStatusCard: some View {
        GroupedCard {
            ForEach(Self.options, id: \.self) { option in
                GroupedRow.select(Text(verbatim: AthleteStatusWords.name(option, locale: locale)),
                                  detail: option == .normal ? model.normalDetail.map { Text(verbatim: $0) } : nil,
                                  isSelected: model.selection == option,
                                  identifier: "status.option.\(option.rawValue)") {
                    model.select(option)
                }
            }
        }
    }

    private var whenCard: some View {
        GroupedCard(Text(verbatim: String(localized: "status.when.title", defaultValue: "When", bundle: bundle, locale: locale,
                                          comment: "Status sheet: the title of the group that says how long the status lasts."))) {
            GroupedRow.select(Text(verbatim: String(localized: "status.until.open", defaultValue: "Until I change it", bundle: bundle,
                                                    locale: locale, comment: "Status sheet: the status has no end date.")),
                              isSelected: !model.endsOnDate, identifier: "status.until.open") {
                model.setEndsOnDate(false)
            }
            GroupedRow.select(Text(verbatim: String(localized: "status.until.date", defaultValue: "Until a date", bundle: bundle,
                                                    locale: locale, comment: "Status sheet: the status ends on a chosen day.")),
                              isSelected: model.endsOnDate, identifier: "status.until.date") {
                model.setEndsOnDate(true)
            }
            if model.endsOnDate {
                let label = Text(verbatim: String(localized: "status.until.label", defaultValue: "Last day", bundle: bundle,
                                                  locale: locale, comment: "Status sheet: the label of the status's last day (a date chip)."))
                ValueChipRow(label, role: .row) {
                    ValueChip(label, date: Binding(get: { model.lastDay }, set: { model.setLastDay($0) }),
                              in: model.lastDayRange, displayedComponents: .date)
                        .environment(\.timeZone, model.calendar.timeZone)
                        .environment(\.calendar, model.calendar)
                        .accessibilityIdentifier("status.until.day")
                }
            }
        }
    }

    @ViewBuilder private var footnote: some View {
        if designRyft {
            ryftFootnote
        } else {
            existingFootnote
        }
    }

    /// The first sentence of the original footer introduces the options. The wellness note follows them.
    private var ryftFootnote: some View {
        Text(verbatim: String(localized: "RYFT is a wellness tool, not a medical device. Talk to a doctor about health concerns.",
                              bundle: bundle, locale: locale))
        .ryftType(.bodySmall)
        .foregroundStyle(Theme.Ryft.muted)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var existingFootnote: some View {
        VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
            Text(verbatim: String(localized: "status.footer",
                                  defaultValue: "A status pauses today's training range and keeps these days out of your trend averages. RYFT doesn't assess your health.",
                                  bundle: bundle, locale: locale,
                                  comment: "Status sheet: the footnote under the options. Descriptive only, no advice."))
            Text(verbatim: String(localized: "RYFT is a wellness tool, not a medical device. Talk to a doctor about health concerns.",
                                  bundle: bundle, locale: locale))
        }
        .font(.ryft(.caption))
        .foregroundStyle(Theme.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var statusDescription: String {
        String(localized: "status.footer",
               defaultValue: "A status pauses today's training range and keeps these days out of your trend averages. RYFT doesn't assess your health.",
               bundle: bundle, locale: locale)
    }

    // MARK: the notice (design-spec §2.4)

    @ViewBuilder private var notice: some View {
        if model.isOffline {
            InlineMessage(message: String(localized: "status.offline",
                                          defaultValue: "You're offline. RYFT can't change your status until you're back online.",
                                          bundle: bundle, locale: locale,
                                          comment: "Status sheet: the iPhone is offline; nothing is saved or queued."),
                          systemImage: "wifi.exclamationmark", identifier: "status.offline")
        } else if let notice = model.notice {
            switch notice {
            case .consent(let canHelp):
                if canHelp {
                    InlineMessage(message: consentNotice, systemImage: "hand.raised", identifier: "status.consent",
                                  action: (title: reviewConsentTitle, perform: { model.reviewConsent() }),
                                  actionIdentifier: "status.consent.review")
                } else {
                    InlineMessage(message: String(localized: "status.consent.notYet",
                                                  defaultValue: "Setting a status needs a privacy update that isn't out yet.",
                                                  bundle: bundle, locale: locale,
                                                  comment: "Status sheet: RYFT refused the status for consent, and no privacy policy that names it exists yet, so agreeing can't help. Nothing was saved."),
                                  systemImage: "hand.raised", identifier: "status.consent")
                }
            case .invalidDate(let details):
                InlineMessage(message: String(localized: "status.error.date", defaultValue: "That date can't be used.", bundle: bundle,
                                              locale: locale, comment: "Status sheet: RYFT refused the last day (out of range). Nothing was saved."),
                              systemImage: "exclamationmark.circle", details: details, identifier: "status.error")
            case .failed(let failure, let details):
                InlineMessage(message: model.failureMessage(failure),
                              systemImage: "exclamationmark.circle", details: details,
                              retry: { await save() }, identifier: "status.error")
            }
        }
    }

    private func save() async {
        if await model.save(), model.announcement == nil { dismiss() }
    }

    // MARK: words

    private var title: String {
        if designRyft { return ryftTitle }
        return String(localized: "status.sheet.title", defaultValue: "Status", bundle: bundle, locale: locale,
               comment: "Status sheet: the title (the user tells RYFT how today is: sick, injured, travelling, on a break).")
    }

    private var ryftTitle: String {
        String(localized: "coach.status.action", defaultValue: "Set a status", bundle: bundle, locale: locale)
    }

    private var applyTitle: String { String(localized: "Apply", bundle: bundle, locale: locale) }

    private var closeTitle: String { String(localized: "Close", bundle: bundle, locale: locale) }
    private var saveTitle: String { designRyft ? applyTitle : String(localized: "Save", bundle: bundle, locale: locale) }

    private var consentNotice: String {
        String(localized: "status.consent.notice", defaultValue: "Saving a status needs your consent to a privacy policy that names it.",
               bundle: bundle, locale: locale,
               comment: "Status sheet: RYFT refused the status for consent; agreeing to the newer policy can help. Nothing was saved.")
    }

    private var reviewConsentTitle: String {
        String(localized: "coach.consent.review", defaultValue: "Review consent", bundle: bundle, locale: locale,
               comment: "Coach: the text button that opens the consent screen.")
    }
}

// MARK: - previews (dark; AX3; German for the long strings)

#if DEBUG
@MainActor
private enum StatusSheetPreview {
    static let berlin: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }()

    static func day(_ shift: Int) -> String {
        DayFormat.string(from: DayFormat.shift(.now, days: shift, calendar: berlin), calendar: berlin)
    }

    static func state(_ status: AthleteStatus, from: Int = -2, until: Int? = nil) -> StatusState {
        let period = StatusPeriod(status: status, from: day(from), until: until.map(day), updatedAt: .now)
        return StatusState(status: status, current: period, periods: [period])
    }

    static func view(_ state: StatusState?, locale: Locale = Locale(identifier: "en_GB"),
                     env: AppEnvironment? = nil,
                     _ edit: (AthleteStatusSheetModel) -> AthleteStatusSheetModel = { $0 }) -> some View {
        let model = AthleteStatusSheetModel(store: .preview(state, env: env), locale: locale)
        return AthleteStatusSheet(model: edit(model.previewing()))
            .environment(\.locale, locale)
            .preferredColorScheme(.dark)
    }

    /// The sheet with the Ryft light system on (ADR 0031).
    static func ryftView(_ state: StatusState?, locale: Locale = Locale(identifier: "en_GB"),
                         _ edit: (AthleteStatusSheetModel) -> AthleteStatusSheetModel = { $0 }) -> some View {
        let model = AthleteStatusSheetModel(store: .preview(state, env: nil), locale: locale)
        return AthleteStatusSheet(model: edit(model.previewing()))
            .environment(\.locale, locale)
            .ryftDesignPreview()
    }

    static func unavailable() -> some View {
        let env = AppEnvironment.preview(flags: [.todayRecommendation: true])
        (env.api as? MockPlatformAPI)?.faults["status"] = .init(.status(400, retryAfter: nil), times: 1)
        return view(nil, env: env) { $0.previewing(select: .injured) }
    }
}

#Preview("Status sheet · no status") { StatusSheetPreview.view(.empty) }
#Preview("Status sheet · no status · AX3") {
    StatusSheetPreview.view(.empty).environment(\.dynamicTypeSize, .accessibility3)
}
#Preview("Status sheet · sick, open") { StatusSheetPreview.view(StatusSheetPreview.state(.sick)) }
#Preview("Status sheet · travelling, until a date · German") {
    StatusSheetPreview.view(StatusSheetPreview.state(.travelling, until: 4), locale: Locale(identifier: "de_DE"))
}
#Preview("Status sheet · travelling, until a date · German · AX3") {
    StatusSheetPreview.view(StatusSheetPreview.state(.travelling, until: 4), locale: Locale(identifier: "de_DE"))
        .environment(\.dynamicTypeSize, .accessibility3)
}
#Preview("Status sheet · saving") {
    StatusSheetPreview.view(.empty) { $0.previewing(saving: true, select: .injured) }
}
#Preview("Status sheet · consent notice · German") {
    StatusSheetPreview.view(.empty, locale: Locale(identifier: "de_DE")) {
        $0.previewing(notice: .consent(canHelp: true), select: .sick)
    }
}
#Preview("Status sheet · consent not out yet") {
    StatusSheetPreview.view(.empty) { $0.previewing(notice: .consent(canHelp: false), select: .sick) }
}
#Preview("Status sheet · offline") {
    StatusSheetPreview.view(nil, env: .preview(online: false, flags: [.todayRecommendation: true], demo: false))
}
#Preview("Status sheet · read unavailable") { StatusSheetPreview.unavailable() }
#Preview("Status sheet · failed with Details") {
    StatusSheetPreview.view(.empty) {
        $0.previewing(notice: .failed(.serverError, details: "HTTP 503 · Request ID 01JF8Z3K"), select: .onBreak)
    }
}
#Preview("Status sheet · unknown status") {
    StatusSheetPreview.view(StatusSheetPreview.state(AthleteStatus(rawValue: "parental_leave")))
}
#Preview("Status sheet · Ryft light · no status") { StatusSheetPreview.ryftView(.empty) }
#Preview("Status sheet · Ryft light · travelling, until a date") {
    StatusSheetPreview.ryftView(StatusSheetPreview.state(.travelling, until: 4))
}
#Preview("Status sheet · Ryft light · until a date · German · AX3") {
    StatusSheetPreview.ryftView(StatusSheetPreview.state(.travelling, until: 4), locale: Locale(identifier: "de_DE"))
        .environment(\.dynamicTypeSize, .accessibility3)
}
#Preview("Status sheet · Ryft light · failed with Details") {
    StatusSheetPreview.ryftView(.empty) {
        $0.previewing(notice: .failed(.serverError, details: "HTTP 503 · Request ID 01JF8Z3K"), select: .onBreak)
    }
}
#endif
