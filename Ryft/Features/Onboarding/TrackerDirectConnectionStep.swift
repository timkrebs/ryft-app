import SwiftUI

/// An optional step before Apple Health. The provider catalog decides which selected trackers can be linked.
struct TrackerDirectConnectionStep: View {
    var connections = DirectConnectionsModel()
    let providers: [String]
    let account: String
    let api: any DirectConnectionsAPI
    let browser: () -> any DirectConnectionBrowser
    let showsLockup: Bool
    var progress: FirstRunProgress?
    let back: () -> Void
    let finish: () -> Void

    @Environment(\.appEnvironment) private var env

    var body: some View {
        OnboardingScreen(title: Text("Connect your tracker"),
                         lead: Text("Sign in with your tracker service to choose what data to share with RYFT."),
                         showsLockup: showsLockup, progress: progress) {
            VStack(alignment: .leading, spacing: OnboardingSpec.actionGap) {
                ForEach(connections.providers.filter { providers.contains($0.id) }) { row in connectionCard(row) }
                if let failure = connections.actionFailure ?? connections.loadFailure {
                    InlineMessage(message: failure.message, systemImage: "exclamationmark.circle")
                }
                if !env.connectivity.isOnline {
                    GroupFooter(Text("Connect to the internet to update the connection."))
                } else if !connections.loading, connections.loadFailure != nil {
                    PillButton(Text("Try again"), style: .secondary) { await refresh() }
                }
                GroupFooter(Text("You can continue setup and connect later in Profile → Devices & sync."))
            }
        }
        .pinnedBar {
            PillButton(Text("Continue"), systemImage: PillButton.Icon.confirm) {
                connections.setAccount(nil)
                finish()
            }
            .accessibilityIdentifier("wear.connect.continue")
            LaterButton(title: "Back") {
                connections.setAccount(nil)
                back()
            }
            .accessibilityIdentifier("wear.connect.back")
        }
        .task(id: account) {
            connections.setAccount(account)
            if connections.current == nil { await refresh() }
        }
        .onChange(of: env.connectivity.isOnline) { _, online in
            if online { Task { await refresh() } }
        }
        .onDisappear { connections.setAccount(nil) }
    }

    private func connectionCard(_ row: DirectProviderRow) -> some View {
        let provider = row.id
        let garmin = provider == "garmin"
        let name = garmin ? Text("Garmin Connect") : Text("Suunto")
        return GroupedCard {
            GroupedRow.value(name, value: Text(verbatim: row.status.title), icon: "applewatch",
                             identifier: "wear.connect.status.\(provider)")
            if row.canConnect {
                GroupedRow.action(garmin ? Text("Sign in to Garmin Connect") : Text("Sign in to Suunto"),
                                  systemImage: "arrow.up.right", busy: connections.activeProvider == provider,
                                  identifier: "wear.connect.\(provider)") {
                    Task {
                        guard connections.account == account else { return }
                        await connections.link(provider, api: api, browser: browser(), now: { env.clock.now() })
                    }
                }
                .disabled(!env.connectivity.isOnline || connections.loading || connections.activeProvider != nil)
            }
        }
    }

    private func refresh() async {
        guard connections.account == account, env.connectivity.isOnline else { return }
        await connections.refresh(api)
    }
}

@MainActor
private func trackerConnectionPreview(size: DynamicTypeSize = .large) -> some View {
    TrackerDirectConnectionStep(providers: ["garmin"], account: "preview", api: DirectConnectionPreviewAPI(),
                                browser: { DirectConnectionWebSession() }, showsLockup: true,
                                progress: FirstRunProgress(step: 4, count: 6), back: {}, finish: {})
        .environment(\.appEnvironment, .preview())
        .preferredColorScheme(.dark)
        .dynamicTypeSize(size)
}

#Preview("Connect your tracker") { trackerConnectionPreview() }
#Preview("Connect your tracker · AX3") { trackerConnectionPreview(size: .accessibility3) }

private struct DirectConnectionPreviewAPI: DirectConnectionsAPI {
    func directConnections() async throws -> DirectConnectionsResponse {
        let garmin = DirectConnectionOffer(provider: "garmin", provides: [], history: "", accepting: true)
        return DirectConnectionsResponse(connections: [], available: [garmin], providers: [])
    }
    func startDirectConnection(_ provider: String) async throws -> DirectConnectionStart { throw DirectConnectionFailure.invalidResponse }
    func confirmDirectConnection(_ provider: String, ticket: String) async throws -> DirectConnection {
        throw DirectConnectionFailure.invalidResponse
    }
    func deleteDirectConnection(_ provider: String) async throws -> DirectConnectionDeleted {
        throw DirectConnectionFailure.invalidResponse
    }
}
