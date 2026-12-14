import SwiftUI

struct DirectionNotificationPreview: View {
    private let monogram: String
    private let title: LocalizedStringKey
    private let message: String
    private let time: LocalizedStringKey

    private let monogramTop: CGFloat?

    init(_ title: LocalizedStringKey, message: String, time: LocalizedStringKey, monogram: String, monogramTop: CGFloat? = nil) {
        self.title = title
        self.message = message
        self.time = time
        self.monogram = monogram
        self.monogramTop = monogramTop
    }

    var body: some View {
        HStack(spacing: DirectionSpacing.cardGap) {
            Text(String(monogram)).directionText(.cardTitle)
                .foregroundStyle(DirectionColor.volt)
                .padding(.top, monogramTop ?? 0)
                .frame(minWidth: DirectionSurfaceMetrics.notificationIcon, minHeight: DirectionSurfaceMetrics.notificationIcon,
                       alignment: monogramTop == nil ? .center : .top)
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

#if DEBUG
#Preview {
    DirectionComponentSpecimen.notification.preview
}
#endif
