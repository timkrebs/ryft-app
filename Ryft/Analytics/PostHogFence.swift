#if canImport(PostHog)
import Foundation
import ObjectiveC
import os

/// The SDK's only way out. posthog-ios 3.98.2 builds every request from one `URLSession` made from
/// `config.urlSessionConfiguration` (`PostHogApi`), and a fence class is first in its `protocolClasses`, so a request
/// leaves only while that SDK's session is authorized, and only as `POST https://eu.i.posthog.com/batch`
/// (`AnalyticsDestination.allowedHost`; 3.98.2 builds that path in `PostHogApi.batch`). Everything else fails at once:
/// the remote config `setup` always fetches from `eu-assets.i.posthog.com` (no public switch); `/flags` (it carries
/// `$device_id`) and `/api/push_subscriptions/` (the APNs token) on the allowed host, should a later change ever reach
/// them; the logs and replay endpoints; and whatever `close()`'s flush sends after `stop()` revoked the session. Whether
/// a redirect is asked again is the system's (the SDK's session has no delegate); PostHog's ingestion doesn't redirect.
///
/// **One session per SDK instance.** Each `PostHogSink.start` makes its own subclass (`makeSession`), registered at run
/// time under a name never used again, and puts it first in that SDK's `protocolClasses`. Only the one session class
/// `authorize` named may send; `revoke` (first thing in `PostHogSink.stop()`) and the next `authorize` retire it for
/// good. So a retired SDK stays fenced whatever it still holds: 3.98.2's timer can read a batch from disk just before
/// `stop()` deletes it and upload it later, after a replacement SDK was authorized, and that request is refused by the
/// old SDK's own session class. The base class is never authorized: a configuration built with it sends nothing.
class PostHogFence: URLProtocol {
    enum Authorization {
        case authorized, retired, expired
    }

    /// Which session class may send, and the ones that never may again.
    private struct Sessions {
        var authorized: ObjectIdentifier?
        var whileValid: (@Sendable () -> Bool)?
        var retired: Set<ObjectIdentifier> = []
    }

    /// Static, because URLSession makes its own instances; locked, because URLSession asks from its own queues.
    private static let state = OSAllocatedUnfairLock(initialState: Sessions())

    /// A new session class for one SDK instance, not yet authorized: a subclass registered with the Objective-C runtime
    /// (URLSession asks `canInit` through it, so there `self` is this class). Its name carries a fresh UUID, so no
    /// class is ever made twice. Should the runtime refuse, the base class, which never sends.
    nonisolated static func makeSession() -> PostHogFence.Type {
        let name = "RyftPostHogFence_" + UUID().uuidString.replacingOccurrences(of: "-", with: "")
        guard let made = objc_allocateClassPair(PostHogFence.self, name, 0) else { return PostHogFence.self }
        objc_registerClassPair(made)
        return made as? PostHogFence.Type ?? PostHogFence.self
    }

    /// `session` becomes the only one that may send, and the one before it is retired. A retired session, and the base
    /// class, are never authorized (nothing changes). By `PostHogSink.start`, right before the SDK is set up.
    @discardableResult
    nonisolated static func authorize(_ session: PostHogFence.Type,
                                      whileValid: (@Sendable () -> Bool)? = nil) -> Authorization {
        let id = ObjectIdentifier(session)
        guard id != ObjectIdentifier(PostHogFence.self) else { return .retired }
        return state.withLock { sessions in
            guard !sessions.retired.contains(id) else { return .retired }
            // Renewing an expired session could release a batch that was already queued before expiry.
            if sessions.authorized == id, sessions.whileValid?() == false { return .expired }
            if let current = sessions.authorized, current != id { sessions.retired.insert(current) }
            sessions.authorized = id
            sessions.whileValid = whileValid
            return .authorized
        }
    }

    /// The authorized session is retired, and none may send. First thing in `PostHogSink.stop()`.
    nonisolated static func revoke() {
        state.withLock { sessions in
            if let current = sessions.authorized { sessions.retired.insert(current) }
            sessions.authorized = nil
            sessions.whileValid = nil
        }
    }

    /// Some session may send.
    nonisolated static var isOpen: Bool { state.withLock { $0.authorized != nil && ($0.whileValid?() ?? true) } }

    /// The only paths that may leave: the event batch.
    nonisolated static let allowedPaths: Set<String> = ["/batch", "/batch/"]

    /// True unless `session` is the authorized one and the request is `https://eu.i.posthog.com/batch` exactly (no port,
    /// user or query). An empty query counts as none: 3.98.2's `PostHogApi.getEndpointURL` sets `queryItems` to its
    /// empty variadic list, which writes a bare `?`, so the batch it sends is `…/batch?`. An empty query carries
    /// nothing; one with anything in it is still blocked.
    nonisolated static func blocks(_ request: URLRequest, session: AnyClass) -> Bool {
        let id = ObjectIdentifier(session)
        guard state.withLock({ $0.authorized == id && ($0.whileValid?() ?? true) }), let url = request.url,
              let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              parts.scheme?.lowercased() == "https", parts.host?.lowercased() == AnalyticsDestination.allowedHost,
              parts.port == nil, parts.user == nil, parts.password == nil, parts.percentEncodedQuery?.isEmpty ?? true,
              allowedPaths.contains(parts.path)
        else { return true }
        return false
    }

    /// Claiming a request is what blocks it; an allowed one goes on to the system's HTTP loader. `self` is the session
    /// class URLSession asked; the check is static, so a run-time subclass needs nothing of its own.
    override nonisolated class func canInit(with request: URLRequest) -> Bool {
        PostHogFence.blocks(request, session: self)
    }

    override nonisolated class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override nonisolated func startLoading() {
        client?.urlProtocol(self, didFailWithError: URLError(.cancelled))
    }

    override nonisolated func stopLoading() {}
}
#endif
