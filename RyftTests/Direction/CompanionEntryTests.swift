#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct CompanionEntryTests {
    @Test func aRetryKeepsItsOwnChoiceAndBackCanChangeAnExplicitSkip() {
        typealias Move = DirectionSignInMove
        let question: [DirectionSignInRoute] = [.companion]
        let preview: [DirectionSignInRoute] = [.companion, .preview]
        let account: [DirectionSignInRoute] = [.companion, .preview, .account]
        var attempt = CompanionAttempt()
        let id = attempt.id
        attempt.confirm(nil)
        #expect(Move.finishCompanion.path(from: question) == preview)
        #expect(Move.previewToAccount.path(from: preview) == account)
        #expect(Move.backFromAccount.path(from: account) == preview)
        #expect(Move.exitPreview.path(from: preview) == question)
        attempt.select(.moa)
        #expect(attempt.id == id && attempt.selection == .moa && !attempt.declined)
        #expect(Move.exitCompanion.path(from: question) == [])
        for stale in [[], preview, account, [.account], [.preview]] {
            #expect(Move.exitCompanion.path(from: stale) == nil)
            #expect(Move.finishCompanion.path(from: stale) == nil)
        }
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
