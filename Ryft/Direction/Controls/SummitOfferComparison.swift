#if DEBUG
import SwiftUI

struct SummitOfferComparison: View {
    let model: SummitModel
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.scenePhase) private var scene
    @State private var entered = false
    var motion = DirectionInteractionMotion()

    private var vertical: Bool { size >= .xxLarge }
    private var reduceMotion: Bool { motion.reduceMotion || model.reduced || scene != .active }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("summit_offer_included", tableName: "Direction")
                .directionText(.titleScreen).accessibilityAddTraits(.isHeader)
            Text(model.kind == nil ? "summit_offer_intro_plain" : "summit_offer_intro", tableName: "Direction")
                .directionText(.bodyLParagraph).foregroundStyle(DirectionColor.muted)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 0) {
                if !vertical {
                    HStack(spacing: 4) {
                        Text("summit_offer_features", tableName: "Direction").directionText(.labelStrong)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        column("summit_offer_brand", caption: "summit_offer_free")
                        column("summit_offer_plus", caption: "summit_offer_paid")
                    }
                    .padding(.vertical, 8).accessibilityHidden(true)
                    Divider()
                }
                ForEach(SummitOffer.Feature.allCases, id: \.self) { feature in
                    row(feature)
                    if feature != .nutrition { Divider() }
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 5)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 22))
            .opacity(entered || reduceMotion ? 1 : 0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.32), value: entered)
            Text("summit_offer_sample", tableName: "Direction").directionText(.label)
                .foregroundStyle(DirectionColor.muted).multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
        .onAppear { entered = true }
    }

    private func column(_ title: LocalizedStringKey, caption: LocalizedStringKey) -> some View {
        VStack(spacing: 1) {
            Text(title, tableName: "Direction").directionText(.captionStrong)
            Text(caption, tableName: "Direction").directionText(.microMedium).foregroundStyle(DirectionColor.muted)
        }
        .frame(width: 51)
    }

    private func row(_ feature: SummitOffer.Feature) -> some View {
        let layout = vertical ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6)) : AnyLayout(HStackLayout(spacing: 4))
        return layout {
            Text(String(feature.title)).directionText(.labelMedium)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if vertical {
                HStack {
                    Text("summit_offer_brand", tableName: "Direction").directionText(.captionStrong)
                    freeMark(shared: feature.shared)
                }
                HStack {
                    Text("summit_offer_plus", tableName: "Direction").directionText(.captionStrong)
                    plusMark(shared: feature.shared)
                }
            } else {
                freeMark(shared: feature.shared).frame(width: 51)
                plusMark(shared: feature.shared).frame(width: 51)
            }
        }
        .padding(.vertical, 7).frame(minHeight: 38)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(feature.spoken)))
        .accessibilityIdentifier("summit.offer.feature." + feature.rawValue)
    }

    @ViewBuilder private func freeMark(shared: Bool) -> some View {
        if shared {
            DirectionIconView(.check, size: 15)
        } else {
            Capsule().frame(width: 9, height: 2)
        }
    }

    private func plusMark(shared: Bool) -> some View {
        DirectionIconView(.check, size: 15).frame(width: 22, height: 22)
            .background(DirectionColor.volt.opacity(0.7), in: Circle())
            .scaleEffect(x: 1, y: entered || shared || reduceMotion ? 1 : 0, anchor: .bottom)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.38), value: entered)
    }
}

#Preview {
    ScrollView { SummitOfferComparison(model: SummitModel()).padding(15) }
        .background(DirectionColor.cloud).directionPresented()
}
#endif
