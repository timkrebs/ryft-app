import SwiftUI

struct ProfileQuietWindow: Equatable {
    var from: Int
    var to: Int

    var active: ProfileQuietWindow? { from == to ? nil : self }
}

struct ProfileQuietHoursInput {
    let current: ProfileQuietWindow?
    let suggested: ProfileQuietWindow
    let save: (ProfileQuietWindow?) async -> Void
}

struct ProfileQuietHours: View {
    let input: ProfileQuietHoursInput
    let saving: Bool
    @Environment(\.locale) private var locale
    @State private var draft: ProfileQuietWindow?
    @State private var editing = false
    @State private var submitting = false

    private var window: ProfileQuietWindow? { editing ? draft : input.current }

    var body: some View {
        DirectionCard(radius: 23) {
            VStack(spacing: 0) {
                DirectionSettingsRow(text: Text("profile_quiet_title", tableName: "Direction"),
                                     subtitle: DirectionDetailFormat.text("profile_quiet_detail", locale: locale),
                                     accessory: .toggle(enabled))
                    .accessibilityIdentifier("direction.profile.quiet")
                if window != nil {
                    picker("profile_quiet_start", \.from, id: "direction.profile.quiet.from")
                    picker("profile_quiet_end", \.to, id: "direction.profile.quiet.to")
                }
                if window != input.current {
                    DirectionGateButton(title: Text("save", tableName: "Direction"), busy: submitting) {
                        let selection = window?.active
                        submitting = true
                        Task {
                            await input.save(selection)
                            editing = false
                            submitting = false
                        }
                    }
                    .accessibilityIdentifier("direction.profile.quiet.save")
                    .padding(DirectionSpacing.cardPadding)
                }
            }
        }
        .disabled(saving || submitting)
        .onChange(of: input.current) { editing = false }
    }

    private var enabled: Binding<Bool> {
        Binding(get: { window != nil }, set: { on in
            draft = on ? input.current ?? input.suggested : nil
            editing = true
        })
    }

    // Only wall-clock minutes cross the view boundary. Anchor the pickers to a day without a DST gap.
    private func picker(_ label: LocalizedStringKey, _ key: WritableKeyPath<ProfileQuietWindow, Int>, id: String) -> some View {
        let selection = Binding<Date>(get: {
            Date(timeIntervalSinceReferenceDate: Double((window ?? input.suggested)[keyPath: key]) * 60)
        }, set: { date in
            var next = window ?? input.suggested
            next[keyPath: key] = Int(date.timeIntervalSinceReferenceDate / 60) % 1440
            draft = next
            editing = true
        })
        return DatePicker(selection: selection, displayedComponents: .hourAndMinute) {
            Text(label, tableName: "Direction").directionText(.cardTitle)
        }
        .environment(\.timeZone, .gmt)
        .accessibilityIdentifier(id)
        .frame(minHeight: 44)
        .padding(.horizontal, DirectionSpacing.cardPadding)
        .padding(.bottom, 8)
    }
}

#Preview("Quiet hours") {
    let overnight = ProfileQuietWindow(from: 1350, to: 420)
    ProfileQuietHours(input: .init(current: overnight, suggested: overnight, save: { _ in }), saving: false)
        .padding().directionPresented()
}
