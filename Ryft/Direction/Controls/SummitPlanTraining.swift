#if DEBUG
import SwiftUI

struct SummitTraining: View {
    let model: SummitModel
    private var plan: SummitPlan { model.plan }
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        VStack(spacing: 10) {
            SummitRace(model: model)
            VStack(alignment: .leading, spacing: 8) {
                let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
                layout {
                    Text(verbatim: summit("summit_plan_weeks", 4)).font(.headline).frame(maxWidth: .infinity, alignment: .leading)
                    Button {
                        plan.week = 4
                        model.present(.weeks)
                    } label: {
                        HStack(spacing: 3) {
                            Text(verbatim: summit("summit_plan_all")).font(.subheadline.bold())
                            DirectionIconView(.right, size: 15)
                        }.frame(minHeight: 44).foregroundStyle(DirectionColor.volt)
                    }
                    .buttonStyle(SummitPress())
                    .accessibilityIdentifier("summit.plan.weeks")
                }
                ViewThatFits(in: .horizontal) {
                    days
                    ScrollView(.horizontal) { days }
                }
                Button {
                    plan.week = 4
                    model.present(.unit)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(verbatim: plan.session(4, plan.day, locale)).font(.headline)
                            Text(verbatim: summit("summit_plan_day_\(plan.day)") + " · " + summit("summit_plan_week", 4))
                                .font(.caption.bold()).foregroundStyle(DirectionColor.scoreSecondary)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                        DirectionIconView(.right).frame(width: 44, height: 44)
                            .foregroundStyle(DirectionColor.scoreSurface).background(DirectionColor.cloud, in: Circle())
                    }.contentShape(Rectangle())
                }
                .buttonStyle(SummitPress())
                .accessibilityIdentifier("summit.plan.unit")
            }.summitCard(dark: true)
            proposal
        }
    }

    private var days: some View {
        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { i in
                let selected = plan.day == i
                Button { plan.day = i } label: {
                    VStack(spacing: 5) {
                        Text(verbatim: summit("summit_plan_day_\(i)")).font(.caption.bold())
                        Circle().fill(selected ? DirectionColor.scoreSurface :
                            (plan.unit(4, i).run ? DirectionColor.nightLit : DirectionColor.muted)).frame(width: 7, height: 7)
                    }
                    .foregroundStyle(selected ? DirectionColor.scoreSurface : DirectionColor.pure)
                    .padding(.horizontal, 3).frame(minWidth: 40, maxWidth: .infinity, minHeight: 46)
                    .background(selected ? DirectionColor.volt : DirectionColor.scoreTrack, in: RoundedRectangle(cornerRadius: 13))
                    .padding(.horizontal, 2).contentShape(Rectangle())
                }
                .buttonStyle(SummitPress())
                .accessibilityValue(Text(verbatim: plan.session(4, i, locale)))
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("summit.plan.day.\(i)")
            }
        }
    }

    private var proposal: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SummitAvatar(model: model, pose: .review, size: 40)
                Text(verbatim: plan.adjustment == 0 ? summit("summit_plan_suggest", model.name) : summit("summit_plan_changed")).font(.headline)
            }
            if plan.adjustment == 0 {
                Text(verbatim: summit("summit_plan_suggestion")).font(.subheadline).foregroundStyle(DirectionColor.muted)
            } else {
                ForEach([1, 3], id: \.self) { i in
                    Text(verbatim: summit("summit_plan_day_\(i)") + " · " + plan.session(4, i, locale)).font(.subheadline)
                }
            }
            SummitButton(title: plan.adjustment == 0 ? summit("summit_plan_swap") : summit("summit_plan_edit")) {
                model.present(.proposal(plan.adjustment == 0 ? 1 : 0))
            }.accessibilityIdentifier("summit.plan.adjust")
        }.summitCard()
    }
}

private struct SummitRace: View {
    let model: SummitModel
    @State private var entered = false
    @Environment(\.dynamicTypeSize) private var size
    private var motion = DirectionInteractionMotion()

    var body: some View {
        let reduceMotion = motion.reduceMotion || model.reduced
        let goal = model.plan.goal
        return Button { model.present(.goal) } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: summit("summit_plan_map")).textCase(.uppercase).font(.caption.bold()).tracking(1)
                Text(verbatim: summit("summit_plan_distance_\(goal)")).font(.largeTitle.weight(.black)).tracking(-1.3)
                Text(verbatim: summit("summit_plan_aim_\(goal)")).font(.headline)
                Text(verbatim: summit("summit_plan_weeks", 4)).font(.caption.bold()).padding(8)
                    .background(DirectionColor.pure.opacity(0.8), in: Capsule()).padding(.top, 12)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(16).padding(.trailing, size.isAccessibilitySize ? 0 : 135)
            .padding(.bottom, size.isAccessibilitySize ? 154 : 0)
            .frame(maxWidth: .infinity, minHeight: 184, alignment: .topLeading)
            .foregroundStyle(DirectionColor.scoreSurface).multilineTextAlignment(.leading)
            .background(alignment: .bottomTrailing) {
                SummitRaceMap(progress: entered || reduceMotion ? 1 : 0)
                    .animation(reduceMotion ? nil : .easeOut(duration: 1.4), value: entered)
                    .frame(height: size.isAccessibilitySize ? 150 : nil)
                    .overlay {
                        GeometryReader { proxy in
                            SummitAvatar(model: model, pose: .movement, size: 57)
                                .position(x: proxy.size.width * 0.71, y: proxy.size.height * 0.58)
                        }
                    }
                    .accessibilityHidden(true)
            }
            .background(LinearGradient(colors: [DirectionColor.strain.opacity(0.22), DirectionColor.strain.opacity(0.65)],
                                       startPoint: .leading, endPoint: .trailing))
            .clipShape(RoundedRectangle(cornerRadius: 25))
        }
        .buttonStyle(SummitPress())
        .accessibilityIdentifier("summit.plan.goal")
        .onAppear { entered = true }
    }
}

private struct SummitRaceMap: View, Animatable {
    var progress: Double
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 345, y: size.height / 186)
            let ink = GraphicsContext.Shading.color(DirectionColor.scoreSurface)
            for i in 0..<24 {
                let x = CGFloat(45 + i * 11)
                var path = Path()
                path.move(to: CGPoint(x: x, y: -10))
                path.addQuadCurve(to: CGPoint(x: x + 55, y: 68), control: CGPoint(x: x + 100, y: 21))
                path.addQuadCurve(to: CGPoint(x: x + 73, y: 144), control: CGPoint(x: x + 10, y: 115))
                path.addQuadCurve(to: CGPoint(x: x + 121, y: 222), control: CGPoint(x: x + 136, y: 173))
                context.stroke(path, with: .color(DirectionColor.strain.opacity(0.34)), lineWidth: 1)
            }
            var path = Path()
            path.move(to: CGPoint(x: 190, y: 160))
            path.addCurve(to: CGPoint(x: 226, y: 101), control1: CGPoint(x: 219, y: 131), control2: CGPoint(x: 199, y: 118))
            path.addCurve(to: CGPoint(x: 311, y: 79), control1: CGPoint(x: 253, y: 84), control2: CGPoint(x: 294, y: 125))
            path.addCurve(to: CGPoint(x: 266, y: 12), control1: CGPoint(x: 328, y: 33), control2: CGPoint(x: 232, y: 52))
            context.stroke(path.trimmedPath(from: 0, to: progress), with: ink, style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [5, 7]))
            context.stroke(path.trimmedPath(from: 0, to: progress * 0.28), with: ink, style: StrokeStyle(lineWidth: 5, lineCap: .round))
            let start = Path(ellipseIn: CGRect(x: 184, y: 154, width: 12, height: 12))
            context.fill(start, with: .color(DirectionColor.pure))
            context.stroke(start, with: ink, lineWidth: 3)
            context.fill(Path(CGRect(x: 264, y: 10, width: 3, height: 29)), with: ink)
            for i in 0..<12 {
                let box = CGRect(x: 267 + (i % 4) * 7, y: 10 + (i / 4) * 6, width: 7, height: 6)
                context.fill(Path(box), with: (i + i / 4).isMultiple(of: 2) ? .color(DirectionColor.pure) : ink)
            }
        }
    }
}

#Preview("Race week") {
    ScrollView { SummitTraining(model: SummitModel()).padding() }.background(DirectionColor.cloud).directionPresented()
}
#endif
