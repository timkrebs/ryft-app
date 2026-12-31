import CoreLocation
import UIKit

protocol ActivityBackgroundSession: AnyObject, Sendable {
    func invalidate()
}

extension CLBackgroundActivitySession: ActivityBackgroundSession {}

/// Only an authorized GPS session started in the foreground may continue across app
/// switches and screen locks. Background entry never creates a session.
@MainActor
final class ActivityLocationBackground {
    private let enabled: Bool
    private let makeSession: () -> any ActivityBackgroundSession
    private var session: (any ActivityBackgroundSession)?

    init(modes: [String]?, makeSession: @escaping () -> any ActivityBackgroundSession) {
        enabled = modes?.contains("location") == true
        self.makeSession = makeSession
    }

    deinit { session?.invalidate() }

    func beginIfAllowed(recording: Bool, authorized: Bool, foregroundActive: Bool) {
        guard recording, authorized else { stop(); return }
        guard enabled, foregroundActive, session == nil else { return }
        session = makeSession()
    }

    func canContinueWhileBackgrounded(authorized: Bool) -> Bool {
        if !authorized { stop() }
        return session != nil
    }

    func stop() {
        session?.invalidate()
        session = nil
    }
}

/// No manager, permission request or live sequence until a GPS recording explicitly starts.
@MainActor
final class ActivityCoreLocationSource: NSObject, ActivityRouteSource, CLLocationManagerDelegate {
    private var manager: CLLocationManager?
    private var updates: Task<Void, Never>?
    private var receive: (@MainActor (ActivityLocationEvent) -> Void)?
    private let usageDescription: () -> String?
    private let background = ActivityLocationBackground(
        modes: Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") as? [String],
        makeSession: { CLBackgroundActivitySession() }
    )

    init(usageDescription: @escaping () -> String? = {
        Bundle.main.object(forInfoDictionaryKey: "NSLocationWhenInUseUsageDescription") as? String
    }) {
        self.usageDescription = usageDescription
        super.init()
    }

    deinit { updates?.cancel() }

    func start(_ receive: @escaping @MainActor (ActivityLocationEvent) -> Void) {
        stop()
        guard let usageDescription = usageDescription(),
              !usageDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            receive(.unavailable)
            return
        }
        guard UIApplication.shared.applicationState == .active else {
            receive(.interrupted(.now))
            return
        }
        self.receive = receive
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(backgrounded(_:)), name: UIApplication.didEnterBackgroundNotification, object: nil)
        center.addObserver(self, selector: #selector(activated(_:)), name: UIApplication.didBecomeActiveNotification, object: nil)
        let manager = CLLocationManager()
        self.manager = manager
        manager.delegate = self
        if manager.authorizationStatus == .notDetermined {
            receive(.requesting)
            manager.requestWhenInUseAuthorization()
        } else {
            checkAccess(manager)
        }
    }

    func stop() {
        receive = nil
        let center = NotificationCenter.default
        center.removeObserver(self, name: UIApplication.didEnterBackgroundNotification, object: nil)
        center.removeObserver(self, name: UIApplication.didBecomeActiveNotification, object: nil)
        background.stop()
        manager?.delegate = nil
        manager = nil
        updates?.cancel()
        updates = nil
    }

    @objc private func activated(_ notification: Notification) {
        guard let manager else { return }
        // The permission dialog can resolve while UIKit still reports inactive.
        checkAccess(manager)
    }

    @objc private func backgrounded(_ notification: Notification) {
        guard let manager, canContinueWhileBackgrounded(manager) else {
            end(.interrupted(.now))
            return
        }
    }

    private func canContinueWhileBackgrounded(_ manager: CLLocationManager) -> Bool {
        background.canContinueWhileBackgrounded(authorized: Self.hasPreciseAccess(manager))
    }

    private func end(_ event: ActivityLocationEvent) {
        let callback = receive
        stop()
        callback?(event)
    }

    // Core Location delivers this delegate on the run loop that created the manager (main).
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        MainActor.assumeIsolated {
            guard self.manager === manager else { return }
            checkAccess(manager)
        }
    }

    private func checkAccess(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .notDetermined:
            // Initial delegate notification during the prompt, or permission reset mid-track.
            if updates != nil { end(.denied) }
        case .denied, .restricted:
            end(.denied)
        case .authorizedWhenInUse, .authorizedAlways:
            guard manager.accuracyAuthorization == .fullAccuracy else { end(.reducedAccuracy); return }
            let active = UIApplication.shared.applicationState == .active
            guard active, updates == nil, receive != nil else { return }
            background.beginIfAllowed(recording: receive != nil, authorized: Self.hasPreciseAccess(manager), foregroundActive: active)
            let stream = CLLocationUpdate.liveUpdates(.fitness)
            receive?(.searching)
            updates = Task { @MainActor [weak self, weak manager] in
                guard !Task.isCancelled, let manager, self?.manager === manager else { return }
                // Access can change while this task is queued.
                guard Self.hasPreciseAccess(manager) else {
                    self?.end(Self.accessFailure(manager))
                    return
                }
                do {
                    for try await update in stream {
                        guard !Task.isCancelled, let self, self.manager === manager else { return }
                        self.handle(update, manager: manager)
                    }
                } catch {
                    // Neither the error nor its userInfo may leave this source.
                }
                guard !Task.isCancelled, self?.manager === manager else { return }
                self?.end(.unavailable)
            }
        @unknown default:
            end(.unavailable)
        }
    }

    private static func hasPreciseAccess(_ manager: CLLocationManager) -> Bool {
        manager.accuracyAuthorization == .fullAccuracy &&
            (manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways)
    }

    private static func accessFailure(_ manager: CLLocationManager) -> ActivityLocationEvent {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways: .reducedAccuracy
        default: .denied
        }
    }

    private func handle(_ update: CLLocationUpdate, manager: CLLocationManager) {
        guard !update.authorizationDenied, !update.authorizationDeniedGlobally, !update.authorizationRestricted else {
            end(.denied)
            return
        }
        guard !update.accuracyLimited, Self.hasPreciseAccess(manager) else {
            end(Self.accessFailure(manager))
            return
        }
        guard !update.insufficientlyInUse,
              UIApplication.shared.applicationState != .background || canContinueWhileBackgrounded(manager) else {
            end(.interrupted(.now))
            return
        }
        guard !update.serviceSessionRequired else { end(.unavailable); return }
        guard !update.locationUnavailable, let location = update.location else {
            receive?(update.stationary ? .stationary(.now) : .searching)
            return
        }
        let now = Date()
        guard now.timeIntervalSince(location.timestamp) <= TrackPipeline.Tuning.standard.staleAfter else { return }
        receive?(.fix(Self.fix(location, stationary: update.stationary), receivedAt: now))
    }

    static func fix(_ location: CLLocation, stationary: Bool) -> LocationFix {
        LocationFix(timestamp: location.timestamp, latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude,
                    altitude: location.verticalAccuracy >= 0 && location.altitude.isFinite ? location.altitude : nil,
                    horizontalAccuracy: location.horizontalAccuracy, verticalAccuracy: location.verticalAccuracy,
                    speed: location.speed, speedAccuracy: location.speedAccuracy, isStationary: stationary)
    }
}
