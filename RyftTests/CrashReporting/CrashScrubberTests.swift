import Testing
@testable import Ryft

@Suite("Crash reporting: diagnostic scrubbing")
struct CrashScrubberTests {
    /// JWT-shaped for the scrubber (`eyJ…` header, three parts), short and plainly fake for the secret scan.
    private let jwt = "eyJfake.eyJfake.fake-signature"
    private let url = "https://api.ryftlab.de/v1/sync?account=private#fragment"

    @Test func eventKeepsOnlyScrubbedText() {
        let event: [String: Any] = [
            "request": ["url": url, "headers": ["Authorization": "Bearer \(jwt)"], "data": "private body",
                        "cookies": "private cookies", "query_string": "account=private"],
            "user": ["email": "name@example.com"],
            "server_name": "192.0.2.1",
            "extra": ["body": "private body"],
            "message": "GET \(url) for name@example.com from 192.0.2.1",
            "exceptions": ["Bearer \(jwt) from [2001:db8::1]", "JWT \(jwt) and scope fe80::1%en0",
                           "ip:2001:db8::2, account 6a9d227f-e3a0-4775-8037-722ab7987010"],
        ]
        let scrubbed = CrashScrubber.eventFields(event)
        #expect(Set(scrubbed.keys) == ["message", "exceptions"])
        #expect(scrubbed["request"] == nil)
        #expect(scrubbed["message"] as? String == "GET [url] for [email] from [ip]")
        #expect(scrubbed["exceptions"] as? [String] == ["[token] from [ip]", "JWT [token] and scope [ip]", "ip:[ip], account [id]"])
    }

    @Test func breadcrumbAllowsOnlyReviewedFields() throws {
        let breadcrumb = try #require(CrashScrubber.breadcrumb(
            category: "http", type: "http", message: "body text name@example.com",
            data: ["url": url, "method": "POST", "status_code": 204, "reason": "no error",
                   "screen": "ProfileViewController", "state": "foreground", "body": "private body",
                   "headers": ["Authorization": "Bearer \(jwt)"], "ip": "192.0.2.1"]))
        #expect(Set(breadcrumb.data.keys) == ["method", "status_code", "reason", "screen", "state"])
        #expect(breadcrumb.data["url"] == nil)
        #expect(breadcrumb.data["method"] as? String == "POST")
        #expect(breadcrumb.data["status_code"] as? Int == 204)
        #expect(breadcrumb.data["reason"] as? String == "no error")
        #expect(breadcrumb.data["screen"] as? String == "ProfileViewController")
        #expect(breadcrumb.data["state"] as? String == "foreground")
        #expect(breadcrumb.message == nil)
    }

    @Test(arguments: [("touch", "user"), ("ui.click", "default"), ("console", "debug"),
                      ("ui.lifecycle", "ui.click"), ("app.lifecycle", "console")])
    func touchAndConsoleBreadcrumbsAreDropped(category: String, type: String) {
        #expect(CrashScrubber.breadcrumb(category: category, type: type, message: "Private button text",
                                        data: ["screen": "Private text"]) == nil)
    }

    @Test func dottedNamesThatAreNotTokensStayReadable() {
        let value = "Ryft.APIError.decoding in dev.timkrebs.ryft 9.36.1"
        #expect(CrashScrubber.text(value) == value)
    }

    @Test func lifecycleMessageIsScrubbedAndURLIsDropped() throws {
        let breadcrumb = try #require(CrashScrubber.breadcrumb(
            category: "app.lifecycle", type: "navigation", message: "Active at 2001:db8::2 and name@example.com",
            data: ["url": "https://user:password@192.0.2.1/path?hidden#private"]))
        #expect(breadcrumb.message == "Active at [ip] and [email]")
        #expect(breadcrumb.data["url"] == nil)
    }

    @Test func navigationKeepsTheControllerAndDropsTitles() throws {
        let breadcrumb = try #require(CrashScrubber.breadcrumb(
            category: "ui.lifecycle", type: "navigation", message: nil,
            data: ["to": "ProfileViewController", "title": "Private text", "accessibilityIdentifier": "private"]))
        #expect(breadcrumb.data as? [String: String] == ["to": "ProfileViewController"])
    }
}
