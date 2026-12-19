import SwiftUI

typealias DirectionImportSheet<Content: View> = DirectionPromptSheet<Content>
typealias DirectionImportConfirm = DirectionConfirmPrompt

#if DEBUG
#Preview("Discard setup") {
    DirectionImportConfirm(title: "Discard this import?",
                           message: "RYFT forgets what it read from the file and your choices here. The file itself is not changed.",
                           destructive: .init(title: "Discard", identifier: "discard", perform: {}), cancelTitle: "Keep going", cancel: {})
        .directionPresented()
}
#endif
