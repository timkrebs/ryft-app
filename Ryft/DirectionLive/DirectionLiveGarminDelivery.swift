import Foundation

extension DirectionLiveDirectConnection {
    static func deliveryNotes(_ report: ConnectionDeliveries, connection: DirectConnection, locale: Locale, now: Date = .now) -> [String] {
        guard report.state == "known", connection.status == "connected" else { return [] }
        func text(_ key: String) -> String { DirectionUnwiredNotice.localized("delivery_" + key, locale: locale) }
        guard !report.kinds.isEmpty else { return connection.lastDataAt == nil ? [text("empty")] : [] }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = locale
        formatter.unitsStyle = .abbreviated
        func relative(_ date: Date) -> String { formatter.localizedString(for: min(now, date), relativeTo: now) }
        let known = report.kinds.filter { connection.provides.contains($0.kind) && DirectionLiveWearDirect.reading($0.kind) != nil }
        var lines = known.map { delivery -> String in
            let key = DirectionLiveWearDirect.reading(delivery.kind)?.rawValue ?? delivery.kind
            let name = DirectionUnwiredNotice.localized(key, locale: locale)
            // Each kind has its own receipt. A newer delivery may not have been applied yet.
            let stamp = DirectionDetailFormat.sourceStamp(delivery.at, locale: locale)
            switch delivery.state {
            case .applied: return String(format: text("applied"), locale: locale, name, relative(delivery.at), stamp)
            case .held: return String(format: text("held"), locale: locale, name, stamp)
            case .failed: return String(format: text("failed"), locale: locale, name, stamp)
            case .pending, .processing: return String(format: text("processing"), locale: locale, name, stamp)
            }
        }
        if let used = report.lastAppliedAt {
            lines.append(String(format: text("last"), locale: locale, relative(used)))
        } else if known.contains(where: { $0.state == .held }) {
            lines.append(text("unused"))
        }
        return lines
    }
}
