import SwiftUI

extension ReviewScreen {
    var focus: some View {
        Group {
            ReviewHero(data: data, text: copy("fit"), footer: copy("heroFocus"))
            title(copy("next"))
            Text(String(copy("pick"))).font(.caption)
            ForEach(ReviewMetric.allCases, id: \.self) { choice in
                let selected = session.draft == choice
                Button {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.16)) { session.draft = choice }
                } label: {
                    HStack(spacing: 12) {
                        DirectionIconView(.check, size: 14).font(.caption.bold()).opacity(selected ? 1 : 0)
                            .frame(width: 24, height: 24).background(selected ? lime : Ink.hairline, in: Circle())
                        VStack(alignment: .leading, spacing: 5) {
                            Text(String(copy("goal\(choice.suffix)"))).font(.subheadline.weight(.heavy))
                            Text(String(copy("task\(choice.suffix)"))).font(.caption.weight(.medium))
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }.padding(15).background(white, in: RoundedRectangle(cornerRadius: 20))
                        .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(selected ? panel : Color.clear, lineWidth: 2) }
                }.matchedGeometryEffect(id: choice, in: shared)
                    .accessibilityIdentifier("review.goal.\(choice.rawValue)").accessibilityAddTraits(selected ? .isSelected : [])
            }
            if data.trail.example {
                if session.failed { Text(String(copy("error"))).font(.subheadline) }
                action(session.failed ? data.trail.text("trail_retry", locale) : copy("set"), "save") {
                    session.confirm(success: !simulateError || session.failed)
                }
            } else {
                Text(String(copy("preview"))).font(.footnote)
                action(copy("close"), "home", perform: exit)
            }
        }
    }

    @ViewBuilder var today: some View {
        #if DEBUG
        if let saved = session.saved, data.trail.example {
            title(copy("today"))
            Text(String(copy("personal"))).font(.caption)
            ReviewHero(data: data, text: data.firstName.map { copy("welcome", $0) } ?? copy("hello"), footer: copy("heroToday"))
            VStack(alignment: .leading, spacing: 12) {
                HStack { Text(String(copy("mine"))).bold(); Spacer(); Text(String(copy("week"))) }
                Text(String(copy("goal\(saved.suffix)"))).font(.headline)
                Text(String(copy("task\(saved.suffix)")))
                HStack {
                    Text(String(copy("progress\(saved.suffix)")))
                    Spacer()
                    Button { session.choose() } label: {
                        Text(String(copy("change"))).bold().padding(.horizontal, 12).frame(minHeight: 44)
                            .background(Ink.cloud, in: RoundedRectangle(cornerRadius: 12))
                    }.accessibilityIdentifier("review.change")
                }
            }.font(.subheadline).padding().background(white, in: RoundedRectangle(cornerRadius: 22))
                .matchedGeometryEffect(id: saved, in: shared)
            HStack {
                ForEach([82, 24], id: \.self) { value in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(String(copy(value == 82 ? "recovery" : "strain"))).font(.subheadline.bold())
                        Text(String("\(value) %")).font(.title.bold())
                        HStack(spacing: 3) {
                            ForEach(0..<20, id: \.self) { i in
                                Rectangle().fill(i * 5 < value ? Ink.recovery : Ink.trailTrack).frame(height: 12)
                            }
                        }.accessibilityHidden(true)
                    }.padding().foregroundStyle(white).background(panel, in: RoundedRectangle(cornerRadius: 18))
                }
            }
            action(copy("reread"), "reread") { session.page = .analysis }
        }
        #endif
    }
}

#if DEBUG
struct ReviewStudio: View {
    @State private var session = ReviewSession()
    var data = ReviewData.fixture()
    var simulateError = false

    var body: some View {
        ReviewScreen(data: data, session: $session, simulateError: simulateError, canExit: false).directionPresented()
    }
}
#Preview { ReviewStudio() }
#endif
