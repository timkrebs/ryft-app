import SwiftUI

/// The owner (or fixture run) supplies this view's identity. Losing access retires the
/// explanation for this visit. A later grant never inserts it behind All Set.
struct DirectionOnboardingCompletion: View {
    private enum Step: Equatable {
        case location
        case allSet(canGoBack: Bool)
    }

    @State private var step: Step
    private let recordingAvailable: Bool
    private let title: Text?
    private let summary: DirectionSetupSummary?
    private let tour: (() -> Void)?
    private let timeline: [DirectionTimelineStep]
    private let onAllSet: () -> Void
    private let openToday: () -> Void
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }
    private let metrics = DirectionOnboardingMetrics.self

    init(recordingAvailable: Bool, alreadyShown: Bool = false, title: Text? = nil,
         summary: DirectionSetupSummary? = nil, tour: (() -> Void)? = nil,
         timeline: [DirectionTimelineStep], onAllSet: @escaping () -> Void = {}, openToday: @escaping () -> Void) {
        _step = State(initialValue: recordingAvailable && !alreadyShown ? .location : .allSet(canGoBack: false))
        self.recordingAvailable = recordingAvailable
        self.title = title
        self.summary = summary
        self.tour = tour
        self.timeline = timeline
        self.onAllSet = onAllSet
        self.openToday = openToday
    }

    var body: some View {
        page.onChange(of: recordingAvailable) { _, available in
            guard !available else { return }
            withTransaction(\.disablesAnimations, true) {
                step = .allSet(canGoBack: false)
            }
        }
    }

    @ViewBuilder private var page: some View {
        switch step {
        case .location:
            DirectionActivityLocationPage(proceed: {
                guard step == .location else { return }
                withAnimation(reduceMotion ? nil : DirectionMotion.quick) {
                    step = .allSet(canGoBack: true)
                }
            })
        case .allSet(let canGoBack):
            GeometryReader { viewport in
                let back = canGoBack && recordingAvailable ? showLocation : nil
                if let summary, let tour {
                    DirectionSetupOverview(data: summary, title: title, back: back, timeline: timeline, tour: tour, openToday: openToday)
                } else {
                    allSet(compact: viewport.size.height <= metrics.compactCompletionHeight, back: back)
                }
            }
            .onAppear(perform: onAllSet)
        }
    }

    private func showLocation() {
        guard step == .allSet(canGoBack: true), recordingAvailable else { return }
        withAnimation(reduceMotion ? nil : DirectionMotion.quick) {
            step = .location
        }
    }

    private func allSet(compact: Bool, back: (() -> Void)?) -> some View {
        DirectionOnboardingFrame(route: .allSet, title: title, back: back, compactCompletion: compact,
                                 detailGap: compact ? DirectionSpacing.cardGap : nil, actionBottomInset: metrics.rowGap) {
            DirectionOnboardingTimeline(timeline: timeline, compact: compact)
        } actions: {
            VStack(spacing: compact ? metrics.smallGap : 0) {
                Text("ryft_is_not_a_medical_device_and_does_not_re", tableName: "Direction")
                    .directionText(.caption)
                    .foregroundStyle(DirectionColor.muted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, metrics.subtitleInset - DirectionSpacing.controlPadding)
                    .frame(maxWidth: .infinity, minHeight: compact ? nil : metrics.medicalSlot, alignment: .top)
                DirectionPrimaryButton("open_today") {
                    guard case .allSet = step else { return }
                    openToday()
                }
                .accessibilityIdentifier("onboarding.allSet.openToday")
            }
        }
    }
}

#if DEBUG
#Preview("All set · Short screen", traits: .fixedLayout(width: 375, height: 568)) {
    DirectionOnboardingCompletion(recordingAvailable: false,
                                  timeline: DirectionOnboardingCopy.wearableTimeline(locale: Locale(identifier: "de")),
                                  openToday: {})
        .environment(\.locale, Locale(identifier: "de"))
        .directionPresented()
}
#endif
