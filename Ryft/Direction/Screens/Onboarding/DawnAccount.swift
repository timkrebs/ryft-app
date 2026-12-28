import SwiftUI

/// The host supplies the actual providers and legal actions. This page never starts an authorization on its own.
struct DawnAccount<Actions: View>: View {
    let existing: Bool
    let kind: CompanionKind?
    let busy: Bool
    let notice: String?
    let error: String?
    var steps: Int? = nil
    let back: () -> Void
    let switchEntry: () -> Void
    @ViewBuilder let actions: () -> Actions

    @Environment(\.locale) private var locale
    @Environment(\.directionPageVisible) private var visible
    @AccessibilityFocusState private var titleFocused: Bool

    private var preview: CompanionKind? { existing ? nil : kind }

    private var title: String {
        if existing { return DirectionDetailFormat.text("dawn_login_title", locale: locale) }
        guard let preview else { return DirectionDetailFormat.text("dawn_signup_ryft", locale: locale) }
        return DirectionDetailFormat.text("dawn_signup_title", locale: locale, preview.name)
    }

    var body: some View {
        GeometryReader { area in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header.disabled(busy)
                    Text(String(title)).dawnHeading()
                        .accessibilityIdentifier("direction.onboarding.account")
                        .accessibilityFocused($titleFocused)
                        .padding(.top, 14)
                    Text(existing ? "dawn_login_detail" : "dawn_signup_detail", tableName: "Direction")
                        .directionText(.bodyLParagraph).foregroundStyle(DirectionColor.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 8).padding(.bottom, 16)
                    DawnLessonScene(kind: preview, level: 1, label: nil, height: area.size.height < 740 ? 143 : 174)
                        .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card))
                    privacy.padding(.top, 12)
                    if let preview {
                        DirectionGateNote(text: Text(String(DirectionDetailFormat.text("dawn_signup_preview", locale: locale, preview.name))), style: .label)
                            .padding(.top, 10)
                    }
                    Spacer(minLength: 18)
                    if let notice {
                        DirectionGateNote(text: Text(String(notice)))
                            .accessibilityIdentifier("welcome.notice")
                            .padding(.bottom, 12)
                    }
                    if let error {
                        DirectionGateError(message: error).padding(.bottom, 12)
                    }
                    actions()
                    Button(action: switchEntry) {
                        Text(existing ? "dawn_login_switch" : "dawn_signup_switch", tableName: "Direction")
                            .directionText(.bodyMMedium).foregroundStyle(DirectionColor.muted)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(DawnPress())
                    .disabled(busy)
                    .accessibilityIdentifier("direction.dawn.switch")
                }
                .padding(.horizontal, 19).padding(.vertical, 4)
                .frame(minHeight: area.size.height, alignment: .top)
            }
            .scrollIndicators(.hidden)
        }
        .directionRevealIssue(error)
        .background(DirectionColor.cloud.ignoresSafeArea())
        .directionEscape { if !busy { back() } }
        .accessibilityIdentifier("direction.signIn")
        .onAppear { if visible { titleFocused = true } }
    }

    @ViewBuilder private var header: some View {
        if existing {
            ZStack(alignment: .leading) {
                DirectionWordmarkView(width: 42).frame(maxWidth: .infinity)
                    .foregroundStyle(DirectionColor.scoreSurface)
                    .accessibilityHidden(true)
                Button(action: back) {
                    DirectionIconView(.left, size: 20).frame(width: 44, height: 44)
                        .foregroundStyle(DirectionColor.scoreSurface).background(DirectionColor.pure, in: Circle())
                }
                .buttonStyle(DawnPress())
                .accessibilityLabel(Text("dawn_back", tableName: "Direction"))
                .accessibilityIdentifier("firstRun.back")
            }
        } else {
            let count = steps ?? (kind == nil ? 3 : 5)
            DawnHeader(step: count, total: count, back: back, backID: "firstRun.back")
        }
    }

    private var privacy: some View {
        HStack(spacing: 10) {
            DirectionIconView(.shield, size: 22)
                .frame(width: 44, height: 44)
                .background(DirectionColor.volt.opacity(0.45), in: RoundedRectangle(cornerRadius: 14))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text("dawn_signup_choice", tableName: "Direction").directionText(.cardTitle)
                Text(existing ? "dawn_login_access" : "dawn_signup_access", tableName: "Direction")
                    .directionText(.label).foregroundStyle(DirectionColor.muted)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(DirectionColor.scoreSurface)
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.card))
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview("05 · Sign up") {
    DawnAccount(existing: false, kind: .pli, busy: false, notice: nil, error: nil, back: {}, switchEntry: {}) {
        EmptyView()
    }.directionPresented()
}
#Preview("18 · Sign in") {
    DawnAccount(existing: true, kind: nil, busy: false, notice: nil, error: nil, back: {}, switchEntry: {}) {
        EmptyView()
    }.directionPresented()
}
#endif
