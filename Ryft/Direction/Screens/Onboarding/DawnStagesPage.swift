import SwiftUI

struct DawnStagesPage: View {
    let kind: CompanionKind
    let goal: DawnGoal
    let change: () -> Void
    let signup: () -> Void
    let back: () -> Void

    @State private var selected = 1
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.directionPageVisible) private var visible
    @Environment(\.scenePhase) private var scene

    var body: some View {
        DawnLesson(step: 4, title: DirectionDetailFormat.text("dawn_stages_title", locale: locale),
                   detail: DirectionDetailFormat.text("dawn_stages_description", locale: locale, kind.name), back: back,
                   primary: DirectionDetailFormat.text("dawn_stages_signup", locale: locale), primaryID: "direction.dawn.stages.signup", action: signup,
                   secondary: "dawn_stages_change", secondaryID: "direction.dawn.stages.change", alternate: change) { compact in
            DawnLessonScene(kind: kind, level: selected,
                            label: DirectionDetailFormat.text("dawn_xp_level", locale: locale, kind.name, selected),
                            height: compact ? 184 : 211, preview: CrewAscent(kind, from: selected - 1, to: selected))
                .id(selected)
                .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card))
            forms.padding(.top, 9)
            Text("dawn_stages_note", tableName: "Direction").directionText(.label)
                .foregroundStyle(DirectionColor.muted).multilineTextAlignment(.center)
                .frame(maxWidth: .infinity).padding(.top, 6)
            suggestion.padding(.top, 12)
        }
        .onChange(of: kind) { selected = 1 }
    }

    private var forms: some View {
        let count = type.isAccessibilitySize ? 2 : type >= .xxLarge ? 3 : 5
        let columns = Array(repeating: GridItem(.flexible(minimum: 44), spacing: 5), count: count)
        return LazyVGrid(columns: columns, spacing: 6) {
            ForEach(CompanionDrawing.levels, id: \.self) { level in
                form(level)
            }
        }
    }

    private func form(_ level: Int) -> some View {
        let isSelected = selected == level
        let shape = RoundedRectangle(cornerRadius: 14)
        let form = DirectionDetailFormat.text("companion_detail_\(kind.rawValue)_\(level)", locale: locale)
        return Button {
            guard visible, scene == .active else { return }
            selected = level
        } label: {
            VStack(spacing: 0) {
                CompanionFigure(kind: kind, level: level, pose: .celebrate, seconds: 1.3)
                    .frame(height: 48)
                Text(String(DirectionDetailFormat.text("dawn_stages_level", locale: locale, level)))
                    .directionText(.captionStrong).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(DirectionColor.scoreSurface)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, minHeight: 74)
            .background(DirectionColor.volt.opacity(isSelected ? 0.35 : 0), in: shape)
            .background(DirectionColor.pure, in: shape)
            .overlay {
                if isSelected { shape.strokeBorder(DirectionColor.scoreSurface, lineWidth: 2) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(DawnPress())
        .accessibilityLabel(Text(String(DirectionDetailFormat.text("dawn_stages_form", locale: locale, level, form))))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("direction.dawn.stages.level.\(level)")
    }

    private var suggestion: some View {
        HStack(spacing: 10) {
            DirectionIconView(.sparkle, size: 22)
                .frame(width: 44, height: 44)
                .background(DirectionColor.volt.opacity(0.45), in: RoundedRectangle(cornerRadius: 14))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text("dawn_stages_goal", tableName: "Direction").directionText(.cardTitle)
                Text(String(DirectionDetailFormat.text(goal.suggestionKey, locale: locale)))
                    .directionText(.label).foregroundStyle(DirectionColor.muted)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(DirectionColor.scoreSurface)
        .padding(.horizontal, 16).padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.banner))
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview("04 · Stages") {
    DawnStagesPage(kind: .pli, goal: .strength, change: {}, signup: {}, back: {}).directionPresented()
}
#Preview("04 · Large type") {
    DawnStagesPage(kind: .pip, goal: .sleep, change: {}, signup: {}, back: {})
        .environment(\.dynamicTypeSize, .accessibility3).directionPresented()
}
#endif
