import SwiftUI

/// Empty state when there's no Health data: Health access may be off, or the
/// watch isn't writing to Apple Health. HealthKit never tells an app which. With a
/// tracker chosen (`devices.setup`) it names that tracker's app and the catalog's
/// route to RYFT's own permission.
struct HealthAccessHint: View {
    var offersConnection = false
    var showsBusy = false
    @State private var isRequesting = false
    @Environment(\.openURL) private var openURL
    @Environment(\.appEnvironment) private var env
    @Environment(\.locale) private var locale
    @Environment(ScreenModels.self) private var screens: ScreenModels?

    /// The first chosen tracker with an app of its own ("Garmin Connect").
    private var app: String? {
        guard env.flags.isOn(.devicesSetup), let devices = screens?.devices else { return nil }
        return devices.trackers.compactMap(env.trackerCatalog.tracker).first { $0.integration == .vendorApp }?.appTitle
    }

    private var declined: Bool { offersConnection && env.settings.healthIntroDeclined }

    @Environment(\.usesRyftScope) private var designRyft

    var body: some View {
        if designRyft {
            ryftBody
        } else {
            existingBody
        }
    }

    /// The Ryft light system: the card (`RyftCard`), the title with its glyph in Card Title `ink`, the text in Body Small
    /// `muted`, the steps, and the Ryft button (primary to connect, secondary to open Health).
    @ViewBuilder private var ryftBody: some View {
        if declined {
            Card {
                VStack(alignment: .leading, spacing: Theme.Ryft.space(4)) {
                    Label("Apple Health isn't connected", systemImage: "heart.text.square")
                        .ryftType(.cardTitle)
                        .foregroundStyle(Theme.Ryft.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text("Connect it and tap Turn On All when iOS lists what RYFT can read; until then RYFT reads nothing from Apple Health.")
                        .ryftType(.bodySmall)
                        .foregroundStyle(Theme.Ryft.muted)
                        .fixedSize(horizontal: false, vertical: true)
                    PillButton(Text("Connect Apple Health"), busy: isRequesting || showsBusy) {
                        guard !isRequesting, declined else { return }
                        isRequesting = true
                        defer { isRequesting = false }
                        env.analytics.track(.healthAccessRequested)
                        await HealthBootstrap.requestAccess(in: env, using: env.health)
                    }
                    .accessibilityHint(Text("iOS will ask for permission next"))
                    .accessibilityIdentifier("health.connect")
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("health.declined")
        } else {
            Card {
                VStack(alignment: .leading, spacing: Theme.Ryft.space(3)) {
                    Label("No Health data yet", systemImage: "heart.text.square")
                        .ryftType(.cardTitle)
                        .foregroundStyle(Theme.Ryft.ink)
                    if let app {
                        Text(verbatim: String(localized: "RYFT needs \(app) writing to Apple Health, and Apple Health access. Profile → Devices & sync shows how to set up \(app)."))
                            .ryftType(.bodySmall)
                            .foregroundStyle(Theme.Ryft.muted)
                            .fixedSize(horizontal: false, vertical: true)
                        let steps = env.trackerCatalog.healthAccess.value(in: locale)
                        ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                            NumberedStep(number: index + 1, verbatim: step, total: steps.count)
                        }
                    } else {
                        Text("RYFT needs Apple Health access, and your watch app writing to Apple Health (Garmin Connect → More → Settings → Apple Health). Check RYFT's access in Health → your profile → Apps → RYFT.")
                            .ryftType(.bodySmall)
                            .foregroundStyle(Theme.Ryft.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    PillButton(Text("Open Health"), style: .secondary) { HealthLinks.open(with: openURL) }
                        .accessibilityIdentifier("health.openHealth")
                }
            }
            .accessibilityElement(children: .contain)
        }
    }

    @ViewBuilder private var existingBody: some View {
        if declined {
            declinedCard
        } else {
            emptyCard
        }
    }

    private var declinedCard: some View {
        Card {
            VStack(alignment: .leading, spacing: OnboardingSpec.actionGap) {
                Label("Apple Health isn't connected", systemImage: "heart.text.square")
                    .font(.ryft(.headline))
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Connect it and tap Turn On All when iOS lists what RYFT can read; until then RYFT reads nothing from Apple Health.")
                    .font(.ryft(.callout))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                PillButton(Text("Connect Apple Health"), busy: isRequesting || showsBusy) {
                    guard !isRequesting, declined else { return }
                    isRequesting = true
                    defer { isRequesting = false }
                    env.analytics.track(.healthAccessRequested)
                    await HealthBootstrap.requestAccess(in: env, using: env.health)
                }
                .accessibilityHint(Text("iOS will ask for permission next"))
                .accessibilityIdentifier("health.connect")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("health.declined")
    }

    private var emptyCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Label("No Health data yet", systemImage: "heart.text.square")
                    .font(.ryft(.headline))
                    .foregroundStyle(Theme.textPrimary)
                if let app {
                    trackerText(app)
                } else {
                    Text("RYFT needs Apple Health access, and your watch app writing to Apple Health (Garmin Connect → More → Settings → Apple Health). Check RYFT's access in Health → your profile → Apps → RYFT.")
                        .font(.ryft(.callout))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                // Neutral (Nocturne, design.md §P5-1.2): an outline pill, no teal.
                PillButton(Text("Open Health"), style: .secondary) { HealthLinks.open(with: openURL) }
                    .accessibilityIdentifier("health.openHealth")
            }
        }
        .accessibilityElement(children: .contain)
    }

    /// Both places, as the sync check words it: the tracker's app writing, RYFT reading.
    @ViewBuilder private func trackerText(_ app: String) -> some View {
        Text(verbatim: String(localized: "RYFT needs \(app) writing to Apple Health, and Apple Health access. Profile → Devices & sync shows how to set up \(app)."))
            .font(.ryft(.callout))
            .foregroundStyle(Theme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
        let steps = env.trackerCatalog.healthAccess.value(in: locale)
        ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
            NumberedStep(number: index + 1, verbatim: step, total: steps.count)
        }
    }
}

/// Saving workouts was refused (iOS asks only once) or the access was taken away since.
struct HealthWriteAccessHint: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Allow it in Health → Sharing → Apps → RYFT → Workouts.")
                .font(.ryft(.caption))
                .foregroundStyle(Theme.warning)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: Theme.Metrics.itemSpacing)
            // A link in ink, underlined (G2); the sentence before it keeps `warning`: a fault named with its words.
            Button { HealthLinks.open(with: openURL) } label: { Text("Open Health") }
                .ryftLink()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("health.writeAccessHint")
    }
}

// Dark only (NOCTURNE_STYLE §1).
#Preview("Health hint", traits: .sizeThatFitsLayout) {
    DarkPreview { HealthAccessHint() }
}

#Preview("Health hint · Ryft", traits: .sizeThatFitsLayout) {
    HealthAccessHint()
        .padding(Theme.Ryft.screenPadding)
        .ryftDesignPreview()
}

#Preview("Health write access hint", traits: .sizeThatFitsLayout) {
    DarkPreview { Card { HealthWriteAccessHint() } }
}

@MainActor
private func declinedHintPreview(busy: Bool = false, size: DynamicTypeSize = .large) -> some View {
    let env = AppEnvironment.test()
    env.settings.healthIntroDeclined = true
    return DarkPreview { HealthAccessHint(offersConnection: true, showsBusy: busy) }
        .environment(\.appEnvironment, env)
        .dynamicTypeSize(size)
}

#Preview("Health hint · declined", traits: .sizeThatFitsLayout) { declinedHintPreview() }
#Preview("Health hint · declined busy", traits: .sizeThatFitsLayout) { declinedHintPreview(busy: true) }
#Preview("Health hint · declined AX3", traits: .sizeThatFitsLayout) { declinedHintPreview(size: .accessibility3) }
