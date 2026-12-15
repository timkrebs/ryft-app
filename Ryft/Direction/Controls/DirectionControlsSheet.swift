// The prototype's controls, opened by a shake (owner prompt → "Entry: how it runs on the iPhone"; entry.md §2.4): the
// scenario, where it starts and "Reset the prototype". Debug only, English,
// verbatim, as the current app's Debug rows are; never in a string catalog. No SF Symbols.
#if DEBUG
import SwiftUI

struct DirectionControlsSheet: View {
    @Bindable var store: DirectionScenarioStore
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            controls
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
            } footer: {
                Text(verbatim: "Reset restores the fixture choices and starts again with onboarding.")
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

}

/// The controls' sizes: every target at least 44 pt.
enum DirectionControlsMetrics {
    static let minimumTarget: CGFloat = 44
}

#Preview("Controls") {
    DirectionControlsSheet(store: DirectionScenarioStore(options: DirectionLaunchOptions()))
        .directionPresented()
}

#Preview("Controls, offline") {
    DirectionControlsSheet(store: DirectionScenarioStore(options: DirectionLaunchOptions(scenario: .offline, start: .app)))
        .directionPresented()
}
#endif
