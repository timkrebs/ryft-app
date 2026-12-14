// The Debug note that asks the owner to relaunch RYFT, with Close now (entry.md §2.2 finding S3, §2.4, decision O5). The
// prototype holds nothing but its own `direction.` defaults, so ending the process here loses nothing. Debug only,
// English, verbatim, as the current app's Debug rows are.
#if DEBUG
import Foundation
import SwiftUI

struct DirectionRelaunchNote: View {
    enum Reason {
        /// The root's first `.active` found the switch off: the process started before the iPhone was unlocked.
        case startedBeforeUnlock
        /// "Open the current app" stored `direction.prototype = false`.
        case openCurrentApp

        var message: String {
            switch self {
            case .startedBeforeUnlock: return "RYFT started before the iPhone was unlocked. Close it and open it again."
            case .openCurrentApp: return "Close RYFT now, then open it from the Home Screen"
            }
        }
    }

    let reason: Reason

    var body: some View {
        VStack(alignment: .leading) {
            Text(verbatim: reason.message)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                exit(0)
            } label: {
                Text(verbatim: "Close now")
                    .frame(maxWidth: .infinity, minHeight: DirectionControlsMetrics.minimumTarget)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// The controls' sizes: every target at least 44 pt.
enum DirectionControlsMetrics {
    static let minimumTarget: CGFloat = 44
}

#Preview("Relaunch note, before unlock") {
    DirectionRelaunchNote(reason: .startedBeforeUnlock)
        .directionPresented()
}

#Preview("Relaunch note, open the current app") {
    DirectionRelaunchNote(reason: .openCurrentApp)
        .directionPresented()
}
#endif
