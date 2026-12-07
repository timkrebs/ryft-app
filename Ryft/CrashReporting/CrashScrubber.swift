import Darwin
import Foundation

/// Filters diagnostic fields before the SDK stores breadcrumbs or sends reports.
enum CrashScrubber {
    struct BreadcrumbFields {
        let type: String?
        let message: String?
        let data: [String: Any]
    }

    /// The only `user.ip_address` an event carries: unspecified (`0.0.0.0`), so Sentry has no address to locate and
    /// doesn't fall back to the connection's (ADR 0028). Never a person's address.
    static let placeholderIPAddress = "0.0.0.0"

    private static let messageCategories: Set<String> = ["app.lifecycle", "device.event", "navigation", "ui.lifecycle"]
    private static let breadcrumbCategories = messageCategories.union(["http", "network.event"])
    private static let breadcrumbTypes: Set<String> = ["default", "http", "navigation", "system"]
    private static let methods: Set<String> = ["GET", "HEAD", "POST", "PUT", "PATCH", "DELETE", "OPTIONS", "CONNECT", "TRACE"]
    private static let states: Set<String> = ["foreground", "background", "active", "inactive"]

    static func eventFields(_ fields: [String: Any]) -> [String: Any] {
        var result: [String: Any] = [:]
        if let request = fields["request"] as? [String: Any], let url = url(request["url"] as? String) {
            result["request"] = ["url": url]
        }
        result["message"] = (fields["message"] as? String).map(text)
        result["exceptions"] = (fields["exceptions"] as? [String]).map { $0.map(text) }
        return result
    }

    static func contexts(_ contexts: [String: [String: Any]]) -> [String: [String: Any]] {
        // Keep build, device model and OS metadata plus the trace correlation fields. Drop device names,
        // installation IDs, locale, exception userInfo and arbitrary data on the trace.
        let keys: [String: Set<String>] = [
            "app": ["app_identifier", "app_version", "app_build", "in_foreground", "is_active"],
            "device": ["family", "model", "model_id", "arch", "simulator"],
            "os": ["name", "version", "build"],
            "trace": ["trace_id", "span_id", "parent_span_id", "op", "status", "origin"],
        ]
        return keys.reduce(into: [:]) { result, context in
            let fields = contexts[context.key]?.filter { context.value.contains($0.key) } ?? [:]
            if !fields.isEmpty { result[context.key] = fields }
        }
    }

    static func breadcrumb(category: String, type: String?, message: String?, data: [String: Any]) -> BreadcrumbFields? {
        guard breadcrumbCategories.contains(category), type.map(breadcrumbTypes.contains) ?? true else { return nil }
        var allowed: [String: Any] = [:]
        // URL identifies the route. Drop credentials, query and fragment before retaining it.
        allowed["url"] = url(data["url"] as? String)
        // HTTP verb and response status are protocol metadata.
        if let method = data["method"] as? String, methods.contains(method) { allowed["method"] = method }
        if let status = data["status_code"] as? Int, (100...599).contains(status) { allowed["status_code"] = status }
        // The network integration derives the reason from the HTTP status code.
        if category == "http", let reason = data["reason"] as? String { allowed["reason"] = text(reason) }
        // The screen field and the navigation destination are controller class names supplied by the SDK.
        allowed["screen"] = controllerName(data["screen"])
        if category == "ui.lifecycle" || category == "navigation" {
            allowed["to"] = controllerName(data["to"])
        }
        // App lifecycle state is an SDK token.
        if let state = data["state"] as? String, states.contains(state) { allowed["state"] = state }
        return BreadcrumbFields(type: type, message: messageCategories.contains(category) ? message.map(text) : nil,
                                data: allowed)
    }

    static func text(_ input: String) -> String {
        let input = replace(bearer, in: input, with: "[token]")
        var output = ""
        var cursor = input.startIndex
        let range = NSRange(input.startIndex..., in: input)
        for match in urls.matches(in: input, range: range) {
            guard let matchRange = Range(match.range, in: input) else { continue }
            output += redact(String(input[cursor..<matchRange.lowerBound]))
            output += url(String(input[matchRange])) ?? "[url]"
            cursor = matchRange.upperBound
        }
        return output + redact(String(input[cursor...]))
    }

    private static func url(_ input: String?) -> String? {
        guard let input, !input.isEmpty else { return nil }
        let base = String(input.prefix { $0 != "?" && $0 != "#" })
        guard var parts = URLComponents(string: base),
              (parts.scheme != nil && parts.host != nil) || base.hasPrefix("/") else { return nil }
        parts.user = nil
        parts.password = nil
        let path = redact(parts.path)
        if path != parts.path { parts.path = path }
        guard let sanitized = parts.string else { return nil }
        return redactAddresses(sanitized)
    }

    private static func redact(_ input: String) -> String {
        let result = replace(bearer, in: input, with: "[token]")
        let withoutEmail = replace(email, in: result, with: "[email]")
        let withoutAddresses = redactAddresses(withoutEmail)
        let withoutIdentifiers = replace(uuid, in: withoutAddresses, with: "[id]")
        return replace(jwt, in: withoutIdentifiers, with: "[token]")
    }

    private static func controllerName(_ value: Any?) -> String? {
        guard let name = value as? String, name.range(
            of: #"^[A-Za-z_$][A-Za-z0-9_.$]*(?:<[A-Za-z0-9_.$ ,<>]+>)?$"#, options: .regularExpression) != nil else { return nil }
        return text(name)
    }

    private static func redactAddresses(_ input: String) -> String {
        var result = input
        let range = NSRange(input.startIndex..., in: input)
        for match in ipv6.matches(in: input, range: range).reversed() {
            guard let addressRange = Range(match.range, in: result) else { continue }
            let address = result[addressRange].trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
            let literal = address.prefix { $0 != "%" }
            var parsed = in6_addr()
            if String(literal).withCString({ inet_pton(AF_INET6, $0, &parsed) }) == 1 {
                result.replaceSubrange(addressRange, with: "[ip]")
            }
        }
        return replace(ipv4, in: result, with: "[ip]")
    }

    private static func replace(_ expression: NSRegularExpression, in input: String, with replacement: String) -> String {
        expression.stringByReplacingMatches(in: input, range: NSRange(input.startIndex..., in: input), withTemplate: replacement)
    }

    private static func expression(_ pattern: String) -> NSRegularExpression {
        do {
            return try NSRegularExpression(pattern: pattern)
        } catch {
            preconditionFailure("Invalid crash-reporting scrubber pattern")
        }
    }

    private static let urls = expression(#"(?i)(?:[a-z][a-z0-9+.-]*://|(?<![\w/])(?=/[\w.~%-]))[^\s<>"']+"#)
    private static let bearer = expression(#"(?i)\bBearer[ \t]+[A-Za-z0-9._~+/\-=]+"#)
    private static let email = expression(#"(?i)[a-z0-9.!#$%&'*+/=?^_{}|~-]+@[a-z0-9-]+(?:\.[a-z0-9-]+)+"#)
    /// A JWT's header is base64url JSON, so it starts `eyJ` (`{"`). Requiring it keeps versions (`9.36.1`), bundle ids
    /// and module-qualified type names (`Ryft.APIError.decoding`) readable in exception values.
    private static let jwt = expression(#"(?<![A-Za-z0-9_-])eyJ[A-Za-z0-9_-]*\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]*(?![A-Za-z0-9_-])"#)
    private static let uuid = expression(#"(?i)\b[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\b"#)
    private static let ipv4 = expression(#"(?<![A-Za-z0-9_.])(?:[0-9]{1,3}\.){3}[0-9]{1,3}(?![A-Za-z0-9_]|\.[0-9])"#)
    private static let ipv6 = expression(
        #"(?i)(?<![a-z0-9_])(?:\[[0-9a-f:]*:[0-9a-f:.]+(?:%[a-z0-9_.~-]+)?\]|"# +
        #"[0-9a-f:]*:(?:[0-9]{1,3}(?:\.[0-9]{1,3}){3}|[0-9a-f:]*)(?:%[a-z0-9_~-]+)?)(?![a-z0-9_:])"#)
}
