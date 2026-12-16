import SwiftUI

@MainActor
enum DirectionGateCopy {
    static var continueTitle: Text { Text("Continue") }
    static var notNowTitle: Text { Text("Not now") }
    static var detailsTitle: Text { Text("Details") }
    static var privacyNote: Text { Text("Change this any time in Profile → Privacy.") }

    static var analyticsPoints: [DirectionGatePoint] {
        [
            .init(icon: .gauge, title: Text("What is counted"),
                  detail: Text("""
                               Which screens and features are used, including food search, food logging and syncs \
                               (a sync button, pull to refresh or opening the app), with counts and timings as ranges; onboarding progress; \
                               errors shown with their status codes; and when the app is installed, opened or closed, \
                               with the app and iOS version and the device type.
                               """)),
            .init(icon: .heart, title: Text("What is not"),
                  detail: Text("No health data, scores, sleep or workout details, foods or what you search for, names or free text.")),
            .init(icon: .user, title: Text("Your ID"), detail: Text("A random ID for this install. Never your account or email.")),
            .init(icon: .shield, title: Text("Where it goes"), detail: Text("Not used for tracking or ads. Sent to PostHog, in the EU.")),
        ]
    }

    static func crashChoices(selection: CrashReporting.OptIn? = nil, disabled: Bool = false,
                             answer: @escaping (Bool) -> Void) -> DirectionCrashReportsChoices {
        DirectionCrashReportsChoices(
            title: Text("Send crash reports?", comment: "Heading for the crash reporting opt-in question."),
            detail: Text("""
                         If RYFT crashes or hits an error, it sends a report to Sentry in the EU with where in the code it failed, \
                         the screens just before it (without their contents), the app and iOS version and the device model, \
                         but nothing about your health, your location or who you are.
                         """, comment: "Crash reporting opt-in explanation of what RYFT sends to Sentry."),
            share: Text("Send crash reports", comment: "Accept the crash reporting opt-in."),
            decline: Text("Don't send", comment: "Decline the crash reporting opt-in."),
            selection: selection.map { $0 == .optedIn }, disabled: disabled, answer: answer)
    }

}
