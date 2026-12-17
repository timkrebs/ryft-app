import SwiftUI

struct DirectionWelcomeCard: View {
    static let route: DirectionRoute = .help

    @Environment(\.directionOpen) private var open
    private let close: () -> Void

    init(close: @escaping () -> Void) {
        self.close = close
    }

    var body: some View {
        DirectionAnnouncementCard("welcome_to_the_ryft_beta", badge: "new", detail: "tell_us_what_works_and_what_doesnt",
                                  link: "take_a_look", openID: "direction.today.welcome", closeID: "direction.today.welcome.close",
                                  open: { open(Self.route) }, close: close)
    }
}

#if DEBUG
#Preview {
    DirectionWelcomeCard {}
        .padding(DirectionSpacing.cardPadding)
        .directionPresented()
}
#endif
