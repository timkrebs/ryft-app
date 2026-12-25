#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct CompanionEntryTests {
    @Test func aRetryKeepsItsOwnChoiceAndBackCanChangeAnExplicitSkip() {
        var draft = DawnAttempt()
        draft.begin(nil)
        draft.advance(from: .goal)
        #expect(draft.kind == nil && draft.path == [.goal, .signup])
        draft.path = []
        draft.begin(.moa)
        draft.advance(from: .goal)
        #expect(draft.kind == .moa && draft.path == [.goal, .lesson])
        draft.advance(from: .forms)
        #expect(draft.path.last == .lesson)
    }

    @Test(arguments: ["en_US", "de_DE"])
    func voiceOverGetsOneSelectedButtonWithItsLine(_ language: String) async throws {
        let locale = Locale(identifier: language)
        let picker = CompanionChoice(selection: .constant(.moa), back: {}, finish: { _ in })
            .directionPresented().environment(\.locale, locale).environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: 393, height: 852, deviceInsets: .init(top: 59, left: 0, bottom: 34, right: 0), picker) { host in
            try await host.settle()
            let nodes = host.nodes()
            for kind in CompanionKind.allCases {
                let buttons = nodes.filter { $0.identifier == "companion." + kind.id }
                try #require(buttons.count == 1)
                let button = buttons[0]
                #expect(button.label == kind.name && button.traits.contains(.button))
                #expect(button.frame.height >= 44 && button.frame.width >= 44)
                #expect(button.isSelected == (kind == .moa))
                if kind == .moa {
                    let line = DirectionUnwiredNotice.localized("companion_moa", locale: locale)
                    #expect(button.value == line)
                    #expect(!nodes.contains { $0.label == line })
                }
            }
        }
    }
}
#endif
