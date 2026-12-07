import SwiftUI

/// Profile → Privacy and data's crash-reporting choice for the current account.
struct CrashReportsRow: View {
    @Environment(\.appEnvironment) private var env

    var body: some View {
        let reporting = env.crashReporting
        let account = AccountBinding(env)
        CrashReportsToggle(isOn: Binding(get: { reporting.isEnabled },
                                         set: { if account.isCurrent(in: env) { reporting.setEnabled($0) } }))
    }
}

private struct CrashReportsToggle: View {
    @Binding var isOn: Bool

    var body: some View {
        GroupedRow.toggle(Text("Crash reports", comment: "Profile → Privacy and data crash-reporting switch."),
                          detail: Text("""
                                       When RYFT crashes, freezes or hits an error, it sends a report to Sentry in the EU: \
                                       where it failed in the code, the screens and requests just before it (without their contents), \
                                       the app version, the device model and the iOS version. Never your health data, your account or your e-mail.
                                       """,
                                       comment: "Profile → Privacy and data explains what a crash report contains."),
                          identifier: ProfileRow.crashReports.identifier, isOn: $isOn)
    }
}

#Preview("Profile · Privacy · crash reports on · dark") {
    DarkPreview {
        GroupedCard { CrashReportsToggle(isOn: .constant(true)) }
            .toggleStyle(.ryft)
    }
}

#Preview("Profile · Privacy · crash reports off · dark") {
    DarkPreview {
        GroupedCard { CrashReportsToggle(isOn: .constant(false)) }
            .toggleStyle(.ryft)
    }
}
