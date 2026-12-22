import SwiftUI

/// The device silhouette grows with the samples. Only the empty space below them fades away.
struct DirectionNotificationLockScreen: View {
    let now: Date
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let style = Date.FormatStyle(locale: locale, timeZone: timeZone)
        let samples = DirectionOnboardingCopy.notificationSamples(locale: locale)
        VStack(spacing: 0) {
            VStack(spacing: 2) {
                Text(String(now.formatted(style.weekday(.wide).day().month(.wide))))
                    .directionText(.labelMedium).foregroundStyle(DirectionColor.pure.opacity(0.7))
                    .accessibilityIdentifier("notifications.date")
                Text(String(now.formatted(style.hour(.defaultDigits(amPM: .omitted)).minute(.twoDigits))))
                    .directionText(.scoreXL).monospacedDigit().foregroundStyle(DirectionColor.pure)
                    .lineLimit(1).minimumScaleFactor(0.35)
                    .accessibilityIdentifier("notifications.time")
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: 225, minHeight: 102, alignment: .top)
            .padding(.top, 46)
            VStack(spacing: DirectionOnboardingMetrics.sampleGap) {
                ForEach(samples.indices, id: \.self) { index in
                    sample(samples[index])
                }
            }
            Color.clear.frame(height: 128)
        }
        .background {
            RoundedRectangle(cornerRadius: 40).fill(DirectionColor.carbon)
                .frame(maxWidth: 241)
                .mask {
                    VStack(spacing: 0) {
                        Rectangle()
                        LinearGradient(colors: [DirectionColor.carbon, .clear], startPoint: .top, endPoint: .bottom)
                            .frame(height: 110)
                    }
                }
        }
    }

    private func sample(_ item: DirectionNotificationSample) -> some View {
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 10))
        return layout {
            DirectionWordmarkView(width: DirectionWordmarkView.notificationWidth)
                .foregroundStyle(DirectionColor.carbon)
                .frame(width: 36, height: 36)
                .background(DirectionColor.volt, in: RoundedRectangle(cornerRadius: 10))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(item.title, tableName: "Direction").directionText(.labelStrong)
                    Spacer(minLength: 0)
                    Text("now", tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
                }
                Text(String(item.message)).directionText(.caption).foregroundStyle(DirectionColor.muted)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(DirectionColor.carbon)
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
        .directionEffect(.notificationFloat, in: RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview {
    DirectionNotificationLockScreen(now: .now).padding(32).directionPresented()
}
#endif
