import AVFoundation
import SwiftUI
import os

/// Only the current preview can enable capture. A stopped preview gets a new
/// timeout so a delayed callback from an earlier startup cannot close it.
struct DirectionScanReadiness {
    enum Access { case waiting, running, denied, unavailable }
    private(set) var access: Access = .waiting
    private(set) var deadline: UUID?

    mutating func begin() {
        access = .waiting
        deadline = UUID()
    }

    mutating func rendering(_ visible: Bool) {
        guard deadline != nil || access == .running else { return }
        if visible {
            access = .running
            deadline = nil
        } else if access == .running {
            begin()
        }
    }

    mutating func end(_ state: Access = .waiting) {
        deadline = nil
        access = state
    }
}

struct DirectionScanControls: View {
    let barcode: Bool
    let offersPhoto: Bool
    let active: Bool
    let close: () -> Void
    let selectPhoto: () -> Void
    let selectBarcode: () -> Void
    let manual: () -> Void
    let search: () -> Void
    let pick: () -> Void
    let snap: (MealPhotoCamera.Capture) -> Void
    let lookup: (String) -> Void
    var previewOnly = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var type
    private static let timing = OSSignposter(subsystem: "dev.timkrebs.ryft", category: "camera")
    @State private var startup: OSSignpostIntervalState?
    @State private var camera: DirectionScanCamera?
    @State private var readiness = DirectionScanReadiness()
    @State private var help = false
    @State private var error: LocalizedStringKey?
    @State private var shutter = DirectionScanAttempt()
    @State private var generation = UUID()
    @State private var angle: CGFloat = 90
    @State private var size = CGSize.zero
    @AccessibilityFocusState private var statusFocused: Bool
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }

    private static var cameraSupported: Bool {
        #if targetEnvironment(simulator)
        false
        #else
        true
        #endif
    }

    private var access: DirectionScanReadiness.Access { readiness.access }
    @State private var restart = UUID()
    private struct Lifetime: Equatable {
        let enabled: Bool
        let barcode: Bool
        let restart: UUID
    }
    private var lifetime: Lifetime { Lifetime(enabled: phase == .active && active && !help, barcode: barcode, restart: restart) }
    private var busy: Bool { shutter.current != nil }
    private var canShoot: Bool { lifetime.enabled && access == .running && !busy && size.width > 0 && size.height > 0 }

    var body: some View {
        VStack(spacing: 0) {
            header
            // One camera surface, even while the layout changes during startup.
            GeometryReader { bounds in
                ScrollView {
                    panel(minHeight: 125).frame(minHeight: bounds.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .background(DirectionColor.scoreSurface.ignoresSafeArea())
        .foregroundStyle(DirectionColor.pure)
        .buttonStyle(.plain)
        .multilineTextAlignment(.center)
        .alert(Text("scan_help", tableName: "Direction"), isPresented: $help) {
            if Self.cameraSupported {
                Button("Restart camera") { restart = UUID() }
            }
            Button("Close", role: .cancel) {}
        } message: {
            Text(barcode ? "scan_code_help" : "scan_photo_help", tableName: "Direction")
        }
        .task(id: lifetime) {
            guard !Task.isCancelled else { return }
            stop()
            error = nil
            guard lifetime.enabled, !previewOnly else { return }
            let id = generation
            guard Self.cameraSupported else { readiness.end(.unavailable); return }
            let status = AVCaptureDevice.authorizationStatus(for: .video)
            let allowed = status == .notDetermined ? await AVCaptureDevice.requestAccess(for: .video) : status == .authorized
            guard !Task.isCancelled, generation == id else { return }
            guard allowed else { readiness.end(.denied); return }
            startup = Self.timing.beginInterval("camera-start", id: Self.timing.makeSignpostID())
            readiness.begin()
            let prepared = await DirectionScanCamera.prepare(barcode: barcode)
            guard !Task.isCancelled, generation == id else { return }
            guard let prepared else { stop(.unavailable); return }
            camera = prepared
        }
        .task(id: readiness.deadline) {
            guard let deadline = readiness.deadline else { return }
            do { try await Task.sleep(for: .seconds(4)) } catch { return }
            guard readiness.deadline == deadline else { return }
            Self.timing.emitEvent("preview-timeout")
            stop(.unavailable)
        }
        .task(id: shutter.current) {
            guard let attempt = shutter.current else { return }
            do { try await Task.sleep(for: .seconds(6)) } catch { return }
            guard shutter.current == attempt else { return }
            stop(.unavailable)
        }
        .onDisappear { stop() }
        .directionEscape { stop(); close() }
        .onReceive(NotificationCenter.default.publisher(for: AVCaptureSession.wasInterruptedNotification)) { event in
            interrupt(event)
        }
        .onReceive(NotificationCenter.default.publisher(for: AVCaptureSession.runtimeErrorNotification)) { event in
            interrupt(event)
        }
        .onChange(of: error != nil) { _, value in statusFocused = value }
        .onChange(of: busy) { _, value in statusFocused = value }
    }

    private var header: some View {
        HStack {
            icon("xmark", label: "scan_close", action: { stop(); close() })
                .accessibilityIdentifier("nutrition.scan.close")
            Spacer(minLength: 0)
            Text(barcode ? "scan_code_title" : "scan_photo_title", tableName: "Direction")
                .directionText(.cardTitle).accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            icon("questionmark", label: "scan_help", action: { help = true }).disabled(busy)
        }.padding(.horizontal, 14).padding(.vertical, 6)
    }

    private func panel(minHeight: CGFloat) -> some View {
        VStack(spacing: 10) {
            if access == .denied || access == .unavailable {
                VStack(spacing: 12) {
                    Image(ryftSymbol: "camera.fill").font(.title).accessibilityHidden(true)
                    Text(access == .denied ? "scan_denied" : "scan_unavailable", tableName: "Direction")
                        .directionText(.bodyM)
                    if access == .denied {
                        Button {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        } label: { Text("scan_settings", tableName: "Direction").frame(minHeight: 44) }
                        .foregroundStyle(DirectionColor.volt)
                    } else {
                        Button("Try again") { restart = UUID() }
                            .accessibilityIdentifier("nutrition.scan.retry")
                            .frame(minHeight: 44).foregroundStyle(DirectionColor.volt)
                    }
                }.padding().frame(minHeight: minHeight, maxHeight: .infinity)
            } else {
                preview.frame(minHeight: minHeight)
            }
            if access == .waiting && !previewOnly {
                Text("Starting camera…").directionText(.labelStrong)
                    .accessibilityIdentifier("nutrition.scan.starting")
            }
            if access == .running || previewOnly {
                instruction.padding(.horizontal, 12)
                if barcode && error != nil {
                    Button(action: { stop(); manual() }) { Text("scan_manual", tableName: "Direction").frame(minHeight: 44) }
                        .directionText(.labelStrong).foregroundStyle(DirectionColor.volt)
                }
            }
            if offersPhoto {
                let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(spacing: 2))
                layout {
                    mode(false, action: selectPhoto)
                    mode(true, action: selectBarcode)
                }
                .padding(4).background(DirectionColor.scoreTrack, in: RoundedRectangle(cornerRadius: 28))
                .padding(.horizontal, 14)
                .disabled(busy)
            }
            if access == .running || access == .waiting { shutterRow }
            if access == .running || previewOnly {
                Text(barcode ? "scan_code_tap" : "scan_photo_tap", tableName: "Direction")
                    .directionText(.captionMedium).foregroundStyle(DirectionColor.scoreSecondary)
                    .padding(.bottom, 4)
            } else if access != .waiting {
                alternatives
            }
        }
    }

    private var shutterRow: some View {
        HStack(spacing: 24) {
            icon(barcode ? "number" : "photo", label: barcode ? "scan_manual" : "scan_import",
                 action: { stop(); if barcode { manual() } else { pick() } })
                .disabled(!active || busy)
            trigger
            icon("magnifyingglass", label: "scan_search", action: { stop(); search() }).disabled(busy)
        }
    }

    private var alternatives: some View {
        VStack(spacing: 2) {
            if !barcode && active {
                Button(action: { stop(); pick() }) {
                    Text("Choose from library").frame(minHeight: 44)
                }
            }
            Button(action: { stop(); manual() }) { Text("scan_manual", tableName: "Direction").frame(minHeight: 44) }
            Button(action: { stop(); search() }) { Text("scan_search", tableName: "Direction").frame(minHeight: 44) }
        }.directionText(.labelStrong)
    }

    private var preview: some View {
        GeometryReader { proxy in
            let window = DirectionScanWindow(size: proxy.size, barcode: barcode)
            ZStack {
                if lifetime.enabled, let camera {
                    DirectionScanPreview(camera: camera, angle: $angle) { visible in
                        guard self.camera === camera, lifetime.enabled else { return }
                        readiness.rendering(visible)
                        if visible { finishStartup(rendered: true) }
                    }
                        .id(ObjectIdentifier(camera))
                        .accessibilityHidden(true)
                        .transition(.opacity)
                    LinearGradient(colors: [DirectionColor.scoreSurface, .clear, .clear, DirectionColor.scoreSurface],
                                   startPoint: .top, endPoint: .bottom)
                        .allowsHitTesting(false)
                }
                ScanCorners()
                    .stroke(DirectionColor.volt, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .overlay { if (barcode || busy) && (access == .running || previewOnly) && error == nil && (lifetime.enabled || previewOnly) {
                        ScanSweep(analysing: busy).id(busy)
                    } }
                    .frame(width: window.target.width, height: window.target.height)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: barcode)
                if access == .waiting && !previewOnly {
                    ProgressView().tint(DirectionColor.pure)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
            .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: access == .running)
            .onChange(of: proxy.size, initial: true) { _, value in size = value }
        }.accessibilityHidden(true)
    }

    private var instruction: some View {
        let standard: LocalizedStringKey = barcode ? "scan_code_aim" : "scan_photo_aim"
        return Text(busy ? "scan_reading" : (error ?? standard), tableName: "Direction")
            .directionText(.labelStrong)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 14).padding(.vertical, 8)
            .background(DirectionColor.carbon.opacity(0.85), in: Capsule())
            .accessibilityFocused($statusFocused)
    }

    private func icon(_ name: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(ryftSymbol: name).font(.body.bold()).frame(width: 44, height: 44)
                .background(DirectionColor.pure.opacity(0.14), in: Circle())
        }
        .accessibilityLabel(Text(label, tableName: "Direction"))
    }

    private func mode(_ code: Bool, action: @escaping () -> Void) -> some View {
        let selected = code == barcode
        return Button {
            guard !selected else { return }
            // The lifetime change stops the old session before starting its replacement.
            // A declined or unavailable photo choice may leave the barcode session unchanged.
            action()
        } label: {
            HStack(spacing: 6) {
                Image(ryftSymbol: code ? "barcode" : "sparkles")
                Text(code ? "scan_code" : "scan_photo", tableName: "Direction")
                    .directionText(.labelStrong).fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(selected ? DirectionColor.carbon : DirectionColor.pure)
            .padding(.horizontal, 14).frame(minHeight: 44)
            .background(selected ? DirectionColor.volt : .clear, in: Capsule())
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.15), value: selected)
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var trigger: some View {
        Button(action: capture) {
            Circle().fill(DirectionColor.pure.opacity(busy ? 0.55 : 1))
                .padding(6).overlay(Circle().strokeBorder(DirectionColor.pure, lineWidth: 3))
                .frame(width: 74, height: 74)
                .overlay {
                    if barcode { Image(ryftSymbol: "barcode.viewfinder").font(.title).foregroundStyle(DirectionColor.carbon) }
                }
                .animation(reduceMotion ? nil : .linear(duration: 0.09), value: busy)
        }
        .accessibilityLabel(Text(barcode ? "scan_code_title" : "scan_photo_title", tableName: "Direction"))
        .accessibilityIdentifier("nutrition.scan.shutter")
        .disabled(!canShoot)
    }

    private func interrupt(_ event: Notification) {
        guard let session = event.object as? AVCaptureSession, session === camera?.session else { return }
        stop(.unavailable)
    }

    private func finishStartup(rendered: Bool) {
        guard let startup else { return }
        Self.timing.endInterval("camera-start", startup, "\(rendered ? "rendering" : "stopped", privacy: .public)")
        self.startup = nil
    }

    private func stop(_ state: DirectionScanReadiness.Access = .waiting) {
        finishStartup(rendered: false)
        generation = UUID()
        shutter.invalidate()
        camera?.stop()
        camera = nil
        readiness.end(state)
    }

    private func capture() {
        guard canShoot, let camera, let id = shutter.begin() else { return }
        error = nil
        camera.capture(window: .init(size: size, barcode: barcode), angle: angle) { result in
            guard shutter.consume(id) else { return }
            switch result {
            case .image(let bytes):
                guard let image = UIImage(data: bytes), let capture = MealPhotoCamera.Capture(image) else {
                    stop(.unavailable)
                    return
                }
                stop()
                snap(capture)
            case .code(let value):
                stop()
                lookup(value)
            case .multiple: error = "scan_multiple"
            case .unreadable:
                if barcode { error = "scan_unreadable" } else { stop(.unavailable) }
            }
        }
    }
}

private struct ScanCorners: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let reach = min(37, rect.height / 3)
        for x in [CGFloat(-1), 1] {
            for y in [CGFloat(-1), 1] {
                let point = CGPoint(x: x > 0 ? rect.minX : rect.maxX, y: y > 0 ? rect.minY : rect.maxY)
                path.move(to: CGPoint(x: point.x + reach * x, y: point.y))
                path.addArc(tangent1End: point, tangent2End: CGPoint(x: point.x, y: point.y + reach * y), radius: reach * 0.55)
                path.addLine(to: CGPoint(x: point.x, y: point.y + reach * y))
            }
        }
        return path
    }
}

private struct ScanSweep: View {
    let analysing: Bool
    private var motion = DirectionInteractionMotion()
    @Environment(\.scenePhase) private var phase
    @State private var power = ProcessInfo.processInfo.isLowPowerModeEnabled
    private var reduceMotion: Bool { motion.shouldReduce(lowPower: power) }

    var body: some View {
        GeometryReader { proxy in
            if phase == .active && !reduceMotion {
                TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion || phase != .active)) { tick in
                    let fraction = 0.5 - 0.38 * cos(.pi * tick.date.timeIntervalSinceReferenceDate / (analysing ? 0.65 : 1.8))
                    Capsule().fill(DirectionColor.volt)
                        .frame(width: proxy.size.width * 0.94, height: 2)
                        .position(x: proxy.size.width / 2, y: proxy.size.height * fraction)
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            power = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct DirectionScanAnalysis: View {
    let photo: PreparedMealPhoto?
    let close: () -> Void
    @AccessibilityFocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 20) {
            if let photo, let image = UIImage(data: photo.jpeg) {
                Image(uiImage: image).resizable().scaledToFit().overlay(ScanSweep(analysing: true))
                    .clipShape(RoundedRectangle(cornerRadius: 23)).accessibilityHidden(true)
            }
            Text("scan_analysing", tableName: "Direction").directionText(.cardTitle)
                .multilineTextAlignment(.center).accessibilityFocused($focused)
            Button("Cancel", action: close).frame(minHeight: 44).foregroundStyle(DirectionColor.volt)
        }
        .padding(16).foregroundStyle(DirectionColor.pure)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DirectionColor.scoreSurface.ignoresSafeArea())
        .onAppear { focused = true }
    }
}

#if DEBUG
@MainActor
enum DirectionScanBoard {
    static func controls(barcode: Bool) -> some View {
        DirectionScanControls(barcode: barcode, offersPhoto: true, active: false, close: {}, selectPhoto: {},
                              selectBarcode: {}, manual: {}, search: {}, pick: {}, snap: { _ in }, lookup: { _ in }, previewOnly: true)
    }

    static func review() -> some View {
        NavigationStack {
            DirectionScanReview(model: MockMealPhoto.review(), photo: try? MockMealPhoto.photo(),
                                portions: .init(MockMealPhoto.ready), search: nil, allowsMealTypeChanges: true,
                                now: { MockMealPhoto.ready.createdAt }, directionExit: { _ in })
        }
    }
}

#Preview("Scan – code") { DirectionScanBoard.controls(barcode: true).directionPresented() }
#Preview("Scan – photo") { DirectionScanBoard.controls(barcode: false).directionPresented() }
#Preview("Scan – review") { DirectionScanBoard.review().directionPresented() }
#Preview("Scan – analysis") {
    DirectionScanAnalysis(photo: try? MockMealPhoto.photo(), close: {}).directionPresented()
}
#endif
