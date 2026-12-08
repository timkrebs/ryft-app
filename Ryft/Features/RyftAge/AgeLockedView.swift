import SwiftUI

struct AgeLockedView: View {
    let progress: RyftAgeProgress?
    var needsBirthYear = false
    let staleAt: Date?
    let openProfile: () -> Void
    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize: CGFloat = 34

    var body: some View {
        let copy = RyftAgeCopy(locale: locale)
        VStack(alignment: .leading, spacing: 0) {
            if needsBirthYear {
                Text("Add your birth year").font(.ryft(.headline)).foregroundStyle(Theme.textPrimary)
                Text(RyftAgeCopy.birthYearCaption).padding(.top, 8)
                Button("Add birth year", action: openProfile)
                    .ryftLink()
                    .accessibilityHint(Text(RyftAgeCopy.profileHint))
            } else {
                Text("Not enough data yet").font(.ryft(.headline)).foregroundStyle(Theme.textPrimary)
                if let progress {
                    Text(verbatim: copy.weeks(progress))
                        .font(.ryftNumber(size: numberSize, weight: .light))
                        .foregroundStyle(Theme.textPrimary)
                        .accessibilityLabel(Text(verbatim: copy.weeks(progress, spoken: true)))
                        .padding(.top, 8)
                    ImportProgressBar(fraction: RyftAgeCopy.progress(progress.validWeeks, toward: progress.weeksForPreliminary))
                        .padding(.top, 10)
                    Text(verbatim: copy.collecting(progress, explainsRange: true)).padding(.top, 10)
                    Text("A week counts when it has at least 2 full days. A day is full with steps and a night's sleep, measured or from your morning check-in.")
                        .padding(.top, 12)
                }
            }
            if let staleAt {
                Text(verbatim: copy.lastUpdated(staleAt))
                    .font(.ryft(.caption))
                    .foregroundStyle(Theme.textTertiary)
                    .padding(.top, 6)
            }
        }
        .font(.ryft(.callout))
        .foregroundStyle(Theme.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("age.locked")
    }
}
