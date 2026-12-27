#if DEBUG
import SwiftUI

struct FocusIntroLayout<Content: View>: View {
    let trail: TrailSnapshot
    let metric: ReviewMetric
    let editing: Bool
    let select: (ReviewMetric) -> Void
    let close: () -> Void
    let action: () -> Void
    @ViewBuilder let content: () -> Content
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private typealias Ink = DirectionColor

    private func text(_ key: String) -> String { DirectionDetailFormat.text("week_intro_" + key, locale: locale) }

    var body: some View {
        ScrollView {
            VStack(spacing: DirectionSpacing.cardGap) {
                header
                panorama
                selector
                content().frame(maxWidth: .infinity, alignment: .leading).padding(16)
                    .background(Ink.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.card))
            }.padding(.horizontal, DirectionSpacing.cardPadding)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button(action: action) {
                HStack {
                    Text(String(text(editing ? "save" : "choose"))).directionText(.button)
                    DirectionIconView(.right, size: 16)
                }.frame(maxWidth: .infinity, minHeight: 52).padding(.horizontal, 12)
                    .background(Ink.volt, in: RoundedRectangle(cornerRadius: 19))
            }
            .accessibilityIdentifier(editing ? "focus.editor.save" : "focus.review.choose")
            .padding(.horizontal, DirectionSpacing.cardPadding).padding(.vertical, 8)
            .background(Ink.cloud)
        }
        .buttonStyle(.plain).foregroundStyle(Ink.carbon).background(Ink.cloud)
        .directionPresented()
    }

    private var header: some View {
        HStack(spacing: 4) {
            if editing {
                Button(action: close) {
                    HStack {
                        DirectionIconView(.left, size: 16)
                        Text(String(text("back"))).directionText(.bodyMStrong)
                    }.frame(minHeight: 44)
                }.accessibilityIdentifier("focus.editor.back")
            } else {
                DirectionWordmarkView(width: 65).accessibilityHidden(true)
            }
            Spacer()
            if let kind = trail.companion {
                HStack(spacing: 4) {
                    Circle().fill(Ink.volt).stroke(Ink.carbon).frame(width: 11, height: 11)
                    Text(String(DirectionDetailFormat.text("week_intro_badge", locale: locale, kind.name))).directionText(.captionStrong)
                }
            }
            if !editing {
                Button(action: close) {
                    DirectionIconView(.x, size: 16).frame(width: 44, height: 44)
                }.accessibilityLabel(DirectionDetailFormat.text("recap_close", locale: locale))
                    .accessibilityIdentifier("focus.review.close")
            }
        }
    }

    private var panorama: some View {
        let large = type >= .xxLarge
        return VStack(alignment: .leading, spacing: 6) {
            Text(String(text(editing ? "editor" : "title"))).directionText(.titleLarge)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.trailing, large ? 0 : 104)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: large ? 110 : 28)
            Text(String(text(editing ? "span" : "complete"))).directionText(.labelStrong)
                .foregroundStyle(Ink.pure).padding(.trailing, trail.companion == nil ? 0 : 100)
                .padding(large ? 5 : 0).background(large ? Ink.trailHills[3] : Color.clear, in: RoundedRectangle(cornerRadius: 8))
        }
        .padding(18).frame(maxWidth: .infinity, minHeight: 166, alignment: .leading)
        .background(alignment: .bottomTrailing) {
            ReviewFigure(trail: trail).frame(width: 128, height: 114).padding(.trailing, 12).accessibilityHidden(true)
        }
        .background { TrailPanorama.landscape }
        .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card))
    }

    private var selector: some View {
        let layout = type >= .xxLarge ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
        return layout {
            ForEach(ReviewMetric.allCases, id: \.self) { choice in
                let selected = choice == metric
                Button {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) { select(choice) }
                } label: {
                    HStack(spacing: 4) {
                        DirectionIconView(choice.focusIcon, size: 16)
                        let key = ["recap_sleep", "recap_workouts", "recap_steps"][choice.rawValue]
                        Text(String(DirectionDetailFormat.text(key, locale: locale))).directionText(.labelStrong)
                    }.frame(maxWidth: .infinity, minHeight: 44)
                        .background(selected ? Ink.pure : Color.clear, in: RoundedRectangle(cornerRadius: 13))
                        .contentShape(Rectangle())
                }.accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("focus.metric.\(choice.rawValue)")
            }
        }.padding(3).background(Ink.hairline, in: RoundedRectangle(cornerRadius: 16))
    }
}

#Preview("Focus layout") {
    FocusIntroLayout(trail: ReviewData.fixture(kind: nil).trail, metric: .sleep, editing: false, select: { _ in },
                     close: {}, action: {}) { EmptyView() }
}
#endif
