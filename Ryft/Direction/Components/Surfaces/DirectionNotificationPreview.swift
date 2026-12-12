#if DEBUG
import SwiftUI

struct DirectionNotificationPreview: View {
    private let monogram: String
    private let title: LocalizedStringKey
    private let message: String
    private let time: LocalizedStringKey

    init(_ title: LocalizedStringKey, message: String, time: LocalizedStringKey, monogram: String) {
        self.title = title
        self.message = message
        self.time = time
        self.monogram = monogram
    }

    var body: some View {
        HStack(spacing: DirectionSpacing.cardGap) {
            Text(String(monogram)).directionText(.cardTitle)
                .foregroundStyle(DirectionColor.volt)
                .frame(minWidth: DirectionSurfaceMetrics.notificationIcon, minHeight: DirectionSurfaceMetrics.notificationIcon)
                .background(DirectionColor.carbon, in: RoundedRectangle(cornerRadius: DirectionSurfaceMetrics.notificationIconRadius, style: .circular))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                HStack(alignment: .firstTextBaseline) {
                    Text(title, tableName: "Direction").directionText(.labelStrong)
                    Spacer(minLength: DirectionSurfaceMetrics.iconGap)
                    Text(time, tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
                }
                Text(String(message)).directionText(.caption).foregroundStyle(DirectionColor.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, DirectionSurfaceMetrics.notificationTextTop)
            .frame(minHeight: DirectionSurfaceMetrics.notificationHeight, alignment: .top)
        }
        .foregroundStyle(DirectionColor.carbon)
        .padding(.horizontal, DirectionSurfaceMetrics.tileGap)
        .directionEffect(.notificationFloat, in: RoundedRectangle(cornerRadius: DirectionRadius.banner, style: .circular))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    DirectionComponentSpecimen.notification.preview
}
#endif
