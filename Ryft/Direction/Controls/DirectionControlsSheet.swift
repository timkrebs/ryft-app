// The prototype's controls, opened by a shake (owner prompt → "Entry: how it runs on the iPhone"; entry.md §2.4): the
// scenario, where it starts, the typeface, "Reset the prototype" and "Open the current app". Debug only, English,
// verbatim, as the current app's Debug rows are; never in a string catalog. No SF Symbols.
#if DEBUG
import SwiftUI

struct DirectionControlsSheet: View {
    @Bindable var store: DirectionScenarioStore
    @Environment(\.dismiss) private var dismiss
    /// After "Open the current app": only the relaunch note and Close now.
    @State private var leaving = false

    var body: some View {
        NavigationStack {
            Group {
                if leaving {
                    DirectionRelaunchNote(reason: .openCurrentApp)
                } else {
                    controls
                }
            }
            .navigationTitle(Text(verbatim: "Prototype"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Text(verbatim: "Done")
                            .frame(minWidth: DirectionControlsMetrics.minimumTarget, minHeight: DirectionControlsMetrics.minimumTarget)
                    }
                }
            }
        }
    }

    private var controls: some View {
        Form {
            Section {
                Picker(selection: Self.scenarioSelection(for: store, dismiss: { dismiss() })) {
                    ForEach(DirectionScenario.allCases, id: \.self) { scenario in
                        Text(verbatim: scenario.rawValue).tag(scenario)
                    }
                } label: {
                    Text(verbatim: "Scenario")
                }
                Picker(selection: Binding(get: { store.start }, set: { start in
                    dismiss()
                    store.selectStart(start)
                })) {
                    ForEach(DirectionStart.allCases, id: \.self) { start in
                        Text(verbatim: Self.title(start)).tag(start)
                    }
                } label: {
                    Text(verbatim: "Start")
                }
                Picker(selection: $store.typeface) {
                    ForEach(DirectionTypeface.allCases, id: \.self) { typeface in
                        Text(verbatim: Self.title(typeface)).tag(typeface)
                    }
                } label: {
                    Text(verbatim: "Typeface")
                }
            } footer: {
                Text(verbatim: "Debug builds only. These choices last until RYFT closes.")
            }
            Section {
                NavigationLink {
                    DirectionSpecimen()
                } label: {
                    Text(verbatim: "Specimen")
                }
                Button(role: .destructive) {
                    dismiss()
                    store.reset()
                } label: {
                    Text(verbatim: "Reset the prototype")
                }
                Button {
                    store.openCurrentApp()
                    leaving = true
                } label: {
                    Text(verbatim: "Open the current app")
                }
            } footer: {
                Text(verbatim: "Reset removes the prototype's own settings and starts again with onboarding.")
            }
        }
        .environment(\.defaultMinListRowHeight, DirectionControlsMetrics.minimumTarget)
    }

    static func scenarioSelection(for store: DirectionScenarioStore, dismiss: @escaping () -> Void) -> Binding<DirectionScenario> {
        Binding(get: { store.scenario }, set: { store.selectScenario($0, beforeNavigationReset: dismiss) })
    }

    private static func title(_ start: DirectionStart) -> String {
        switch start {
        case .onboarding: return "Onboarding"
        case .app: return "App"
        }
    }

    private static func title(_ typeface: DirectionTypeface) -> String {
        switch typeface {
        case .system: return "System"
        case .inter: return "Inter"
        }
    }
}

#Preview("Controls") {
    DirectionControlsSheet(store: DirectionScenarioStore(options: DirectionLaunchOptions(), defaults: .standard))
        .directionPresented()
}

#Preview("Controls, Inter and offline") {
    DirectionControlsSheet(store: DirectionScenarioStore(options: DirectionLaunchOptions(scenario: .offline, start: .app, typeface: .inter),
                                                         defaults: .standard))
        .directionPresented()
}
#endif
