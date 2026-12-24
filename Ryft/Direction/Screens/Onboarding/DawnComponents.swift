import SwiftUI

private struct DawnArrow: View {
    var body: some View {
        Path { p in
            p.move(to: CGPoint(x: 3, y: 10))
            p.addLine(to: CGPoint(x: 17, y: 10))
            p.move(to: CGPoint(x: 11, y: 4))
            p.addLine(to: CGPoint(x: 17, y: 10))
            p.addLine(to: CGPoint(x: 11, y: 16))
        }
        .stroke(style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
        .frame(width: 20, height: 20).accessibilityHidden(true)
    }
}

struct DawnHeader: View {
    let step: Int
    let total: Int
    let back: () -> Void
    var backID = "direction.dawn.back"
    @Environment(\.locale) private var locale

    var body: some View {
        HStack(spacing: 16) {
            Button(action: back) {
                DawnArrow().rotationEffect(.degrees(180)).frame(width: 44, height: 44)
                    .background(DirectionColor.pure, in: Circle())
            }
            .buttonStyle(DawnPress())
            .accessibilityLabel(Text("dawn_back", tableName: "Direction"))
            .accessibilityIdentifier(backID)
            HStack(spacing: 5) {
                ForEach(0..<total, id: \.self) { i in
                    Capsule().fill(i < step ? DirectionColor.scoreSurface : DirectionColor.inactive)
                        .frame(maxWidth: 42, maxHeight: 5)
                }
            }
            .frame(height: 5)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(String(DirectionDetailFormat.text("dawn_step", locale: locale, step, total))))
            Color.clear.frame(width: 44, height: 44).accessibilityHidden(true)
        }
        .foregroundStyle(DirectionColor.scoreSurface)
    }
}

struct DawnCTA: View {
    let title: String
    let action: () -> Void
    var began: (() -> Void)?
    @FocusState private var focused: Bool

    var body: some View {
        Button(action: action) {
            Text(String(title)).directionText(.button).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 44).padding(.vertical, 12)
                .frame(maxWidth: .infinity, minHeight: 56)
                .overlay(alignment: .trailing) {
                    DawnArrow()
                        .padding(.trailing, 22).accessibilityHidden(true)
                }
                .foregroundStyle(DirectionColor.pure)
                .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: 32))
        }
        .buttonStyle(DawnPress(began: began))
        .focused($focused)
        .onChange(of: focused) { _, value in if value { began?() } }
    }
}

struct DawnPress: ButtonStyle {
    var began: (() -> Void)?
    private var motion = DirectionInteractionMotion()
    init(began: (() -> Void)? = nil) { self.began = began }

    func makeBody(configuration: Configuration) -> some View {
        let reduceMotion = motion.reduceMotion
        configuration.label
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: configuration.isPressed)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, value in if value { began?() } }
    }
}

extension View {
    func dawnHeading() -> some View {
        font(.largeTitle.weight(.heavy)).tracking(-1.3).foregroundStyle(DirectionColor.scoreSurface)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading).accessibilityAddTraits(.isHeader)
    }
}

#if DEBUG
#Preview {
    VStack {
        DawnHeader(step: 2, total: 5, back: {})
        DawnCTA(title: CompanionKind.pli.name, action: {})
    }.padding().background(DirectionColor.cloud).directionPresented()
}
#endif
