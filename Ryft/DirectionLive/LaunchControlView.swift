import SwiftUI

struct LaunchControlView: View {
    @Environment(\.locale) private var locale
    @Environment(\.appEnvironment) private var env
    @Environment(ScreenModels.self) private var screens
    let blocked: Bool
    @State private var confirmation: Action?
    private enum Action: Identifiable {
        case withdraw, delete
        var id: Self { self }
    }

    private var profile: ProfileViewModel { screens.profile }
    static let store = URL(string: "https://apps.apple.com/app/id6825261963")
    private var busy: Bool { profile.exporting || profile.withdrawingConsent || env.auth.isDeletingAccount }

    var body: some View {
        let owner = AccountBinding(env)
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Image(systemName: blocked ? "lock.shield" : "arrow.down.app")
                    .font(.largeTitle).accessibilityHidden(true)
                Group {
                    if blocked { Text("Your account is on hold.") } else { Text("Update RYFT") }
                }
                .font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                if blocked {
                    Text("Nothing was deleted. Your data stays on this device.")
                } else {
                    Text("This version of RYFT is no longer supported. Update to keep syncing. Your data stays on this device.")
                }
                if !blocked, let store = Self.store {
                    Link(destination: store) {
                        Text("Update RYFT").bold().frame(maxWidth: .infinity, minHeight: 52)
                            .background(DirectionColor.volt, in: Capsule())
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    DirectionActionButton(text: Text("Export my data"), fill: DirectionColor.carbon, ink: DirectionColor.pure,
                                          busy: profile.exporting) {
                        Task { if owner.isCurrent(in: env) { await profile.export() } }
                    }
                    if let file = profile.exported {
                        ShareLink(item: file.url).frame(minHeight: 44)
                    }
                    DirectionActionButton(text: Text("Withdraw consent"), fill: DirectionColor.cloud, ink: DirectionColor.carbon) {
                        confirmation = .withdraw
                    }
                    DirectionActionButton(text: Text("Delete account"), fill: DirectionColor.cloud, ink: DirectionColor.carbon) {
                        confirmation = .delete
                    }
                    if let support = URL(string: "mailto:support@ryftlab.de") {
                        Link(destination: support) {
                            Text("Contact support").frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                        }
                    }
                }
                .tint(DirectionColor.carbon)
                .disabled(busy).padding().frame(maxWidth: .infinity, alignment: .leading)
                .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 24))
                if busy && !profile.exporting { ProgressView() }
                if let error = profile.exportError ?? profile.consentError ?? profile.accountError { Text(error) }
            }
            .foregroundStyle(DirectionColor.carbon).padding(24)
        }
        .background(DirectionColor.cloud.ignoresSafeArea())
        .confirmationDialog(Text("Confirm action"), isPresented: Binding(get: { confirmation != nil },
            set: { if !$0 { confirmation = nil } }), presenting: confirmation) { action in
            Button(action == .withdraw
                   ? String(localized: LocalizedStringResource("Withdraw consent", locale: locale))
                   : String(localized: LocalizedStringResource("Delete account", locale: locale)),
                   role: .destructive) {
                Task {
                    guard owner.isCurrent(in: env), !busy else { return }
                    if action == .withdraw {
                        await profile.withdrawConsent()
                    } else {
                        await profile.deleteAccount(confirmedFor: owner)
                    }
                }
            }
        } message: { action in
            Text(action == .withdraw ? ProfileViewModel.withdrawalConsequences
                : String(localized: LocalizedStringResource("This permanently deletes your account and its data.", locale: locale)))
        }
    }
}

extension LaunchControls {
    var notice: String? { notice(locale: .current) }

    func notice(locale: Locale) -> String? {
        guard let (scope, wait) = record.waits.min(by: { $0.value.due < $1.value.due }) else { return nil }
        switch scope {
        case .connections:
            return wait.paused ? String(localized: LocalizedStringResource("Connecting is paused for maintenance. Try again later.", locale: locale))
                : String(localized: LocalizedStringResource("Connecting is not available right now. Try again later.", locale: locale))
        case .imports:
            return wait.paused ? String(localized: LocalizedStringResource("Imports are paused for maintenance. Try again later.", locale: locale))
                : String(localized: LocalizedStringResource("Imports are not available right now. Try again later.", locale: locale))
        case .training, .sync:
            return wait.paused
                ? String(localized: LocalizedStringResource(
                    "Uploads are paused for maintenance. Your data is safe on this device and uploads later.", locale: locale))
                : String(localized: LocalizedStringResource("Uploads are delayed. Your data is safe on this device and uploads later.", locale: locale))
        }
    }
}

struct LaunchControlNotice: View {
    let controls: LaunchControls
    @Environment(\.locale) private var locale
    var body: some View {
        if let message = controls.notice(locale: locale) {
            Text(message).font(.footnote).foregroundStyle(DirectionColor.carbon).padding().background(DirectionColor.cloud)
        } else if controls.soft != nil, let store = LaunchControlView.store {
            HStack {
                Link("A new version of RYFT is available.", destination: store).frame(minHeight: 44)
                Spacer()
                Button { controls.dismiss() } label: {
                    Image(systemName: "xmark").frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .accessibilityLabel(Text("Dismiss"))
            }
            .padding(.horizontal).foregroundStyle(DirectionColor.carbon).background(DirectionColor.volt)
            .onChange(of: controls.soft, initial: true) { _, _ in controls.markPresented() }
        }
    }
}

#Preview("Update notice") {
    let controls = LaunchControls()
    let config = RemoteConfig(flags: [:], evaluatedAt: .now, ttlSec: 60,
                              appUpdate: BuildPolicy(state: "soft", softMinBuild: "2", hardMinBuild: nil))
    LaunchControlNotice(controls: controls).directionPresented().onAppear { controls.config(config, started: 0) }
}

#Preview("Account hold") {
    let state = AppState.preview()
    LaunchControlView(blocked: true).previewEnvironment(state).directionPresented()
}
