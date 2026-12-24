#if DEBUG
import SwiftUI
import UIKit

struct SummitFoodImage: View {
    private static let image = SummitFoodPhoto.data.flatMap { UIImage(data: $0) }

    var body: some View {
        GeometryReader { area in
            if let image = Self.image {
                Image(uiImage: image).resizable().scaledToFill()
                    .frame(width: area.size.width, height: area.size.height).clipped()
                    .accessibilityLabel(summit("summit_food_photo"))
            }
        }
    }
}

struct SummitFoodCamera: View {
    let model: SummitModel
    @State private var token: UUID?
    @State private var start = Date.now
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    private var active: Bool { model.current == .camera && phase == .active }

    static func position(_ elapsed: Double) -> Double {
        0.1 + 0.395 * (1 - cos(.pi * min(1.6, max(0, elapsed)) / 0.8))
    }

    var body: some View {
        let reduceMotion = reduced || model.reduced || voiceOver
        VStack(alignment: .leading, spacing: 12) {
            SummitFoodImage()
                .frame(height: 225)
                .overlay {
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(DirectionColor.pure.opacity(0.85), lineWidth: 1.5)
                        .padding(13)
                    if token != nil && active && !reduceMotion {
                        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { tick in
                            GeometryReader { area in
                                Capsule().fill(DirectionColor.volt).frame(height: 3).padding(.horizontal, 15)
                                    .shadow(color: DirectionColor.volt.opacity(0.9), radius: 6)
                                    .offset(y: area.size.height * Self.position(tick.date.timeIntervalSince(start)))
                            }
                        }
                        .accessibilityHidden(true)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 22))
            Text(verbatim: summit("summit_food_camera")).font(.subheadline).foregroundStyle(DirectionColor.muted)
            SummitButton(title: summit(token == nil ? "summit_food_scan" : "summit_food_scanning")) {
                guard active, token == nil, let id = model.food.beginScan() else { return }
                start = .now
                token = id
            }
            .accessibilityIdentifier("summit.food.scan")
            .disabled(token != nil)
        }
        .task(id: token) {
            guard let token else { return }
            do { try await Task.sleep(for: .milliseconds(1_600)) } catch { return }
            guard !Task.isCancelled, active, self.token == token, model.food.finish(token) else { return }
            self.token = nil
            model.present(.review)
        }
        .onChange(of: active) { _, visible in if !visible { cancel() } }
        .onDisappear(perform: cancel)
    }

    private func cancel() {
        if let token { model.food.cancel(token) }
        token = nil
    }
}

#Preview("Scan") {
    let model = SummitModel()
    SummitFoodCamera(model: model).padding().directionPresented().onAppear { model.present(.camera) }
}
#endif
