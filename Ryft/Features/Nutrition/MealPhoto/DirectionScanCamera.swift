@preconcurrency import AVFoundation
import ImageIO
import SwiftUI
import Vision

/// A callback belongs to one shutter press in one camera lifetime.
struct DirectionScanAttempt {
    private(set) var current: UUID?

    mutating func begin() -> UUID? {
        guard current == nil else { return nil }
        let id = UUID()
        current = id
        return id
    }

    mutating func consume(_ id: UUID) -> Bool {
        guard current == id else { return false }
        current = nil
        return true
    }

    mutating func invalidate() { current = nil }
}

/// A running capture session is not proof that its preview layer is rendering. Readiness is scoped to one
/// scanner lifetime, so a late callback cannot enable the shutter or cancel a newer attempt's timeout.
struct DirectionScanReadiness {
    private(set) var generation = UUID()
    private(set) var sessionRunning = false
    private(set) var previewRendering = false

    var canCapture: Bool { sessionRunning && previewRendering }

    mutating func reset() {
        generation = UUID()
        sessionRunning = false
        previewRendering = false
    }

    mutating func sessionStarted(_ id: UUID, running: Bool) -> Bool {
        guard generation == id else { return false }
        sessionRunning = running
        return true
    }

    mutating func previewStarted(_ id: UUID) {
        guard generation == id else { return }
        previewRendering = true
    }

    func startupTimedOut(_ id: UUID) -> Bool { generation == id && !canCapture }
}

enum DirectionScanResult: Equatable {
    case image(Data), code(String), multiple, unreadable

    static func barcode(_ codes: [String?]) -> Self {
        guard codes.count <= 1 else { return .multiple }
        guard let first = codes.first, let code = first, FuelMeasure.isCode(code) else { return .unreadable }
        return .code(code)
    }
}

struct DirectionScanWindow: Equatable {
    let size: CGSize
    let barcode: Bool

    var target: CGRect {
        let aspect: CGFloat = barcode ? 1.55 : 1
        let width = min(size.width * (barcode ? 0.70 : 0.94), size.height * 0.94 * aspect)
        let height = width / aspect
        return CGRect(x: (size.width - width) / 2, y: (size.height - height) / 2, width: width, height: height)
    }

    /// The preview is aspect-fill and the target centred. Vision uses an upright, bottom-left unit square.
    func region(image: CGSize) -> CGRect? {
        guard image.width > 0, image.height > 0, size.width > 0, size.height > 0 else { return nil }
        let scale = max(size.width / image.width, size.height / image.height)
        let width = target.width / (scale * image.width)
        let height = target.height / (scale * image.height)
        return CGRect(x: (1 - width) / 2, y: (1 - height) / 2, width: width, height: height)
    }

    func read(_ bytes: Data) -> DirectionScanResult {
        guard let source = CGImageSourceCreateWithData(bytes as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return .unreadable }
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let orientation = CGImagePropertyOrientation(rawValue: properties?[kCGImagePropertyOrientation] as? UInt32 ?? 1) ?? .up
        let rotated = orientation.rawValue >= 5
        let size = CGSize(width: rotated ? image.height : image.width, height: rotated ? image.width : image.height)
        guard let region = region(image: size) else { return .unreadable }
        let request = VNDetectBarcodesRequest()
        request.symbologies = [.ean8, .ean13, .itf14]
        request.regionOfInterest = region
        let handler = VNImageRequestHandler(cgImage: image, orientation: orientation, options: [:])
        do {
            try handler.perform([request])
            return .barcode(request.results?.map(\.payloadStringValue) ?? [])
        } catch { return .unreadable }
    }
}

/// No video frames leave the preview. Only an explicit shutter action produces a still.
/// Session mutations and the pending capture live on one serial queue, including across mode switches.
final class DirectionScanCamera: NSObject, AVCapturePhotoCaptureDelegate, @unchecked Sendable {
    private static let queue = DispatchQueue(label: "ryft.nutrition.camera")
    private let output = AVCapturePhotoOutput()
    // The camera is single-use. A stop may arrive while startup is still waiting on the shared queue.
    private let stopLock = NSLock()
    private var stopped = false
    private var isStopped: Bool { stopLock.withLock { stopped } }
    let session = AVCaptureSession()
    private typealias Completion = @MainActor @Sendable (DirectionScanResult) -> Void
    private var pending: (id: Int64, window: DirectionScanWindow, completion: Completion)?

    func start(_ ready: @escaping @MainActor @Sendable (Bool) -> Void) {
        Self.queue.async { [self] in
            guard !isStopped else { return }
            if session.inputs.isEmpty {
                guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                      let input = try? AVCaptureDeviceInput(device: device), session.canAddInput(input) else {
                    Task { @MainActor in ready(false) }
                    return
                }
                session.beginConfiguration()
                session.sessionPreset = .photo
                session.addInput(input)
                if session.canAddOutput(output) { session.addOutput(output) }
                session.commitConfiguration()
            }
            if !session.outputs.isEmpty, !isStopped { session.startRunning() }
            // startRunning can block. If the view timed out or closed meanwhile, never publish readiness.
            if isStopped {
                if session.isRunning { session.stopRunning() }
                return
            }
            let running = session.isRunning
            Task { @MainActor in ready(running) }
        }
    }

    func stop() {
        stopLock.withLock { stopped = true }
        Self.queue.async { [self] in
            pending = nil
            if session.isRunning { session.stopRunning() }
        }
    }

    func capture(window: DirectionScanWindow, angle: CGFloat,
                 completion: @escaping @MainActor @Sendable (DirectionScanResult) -> Void) {
        Self.queue.async { [self] in
            guard !isStopped, pending == nil, session.isRunning, let connection = output.connection(with: .video),
                  connection.isActive, connection.isVideoRotationAngleSupported(angle) else {
                Task { @MainActor in completion(.unreadable) }
                return
            }
            connection.videoRotationAngle = angle
            let settings = AVCapturePhotoSettings()
            pending = (settings.uniqueID, window, completion)
            output.capturePhoto(with: settings, delegate: self)
        }
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        finish(photo.resolvedSettings.uniqueID, data: error == nil ? photo.fileDataRepresentation() : nil)
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings, error: Error?) {
        if error != nil { finish(resolvedSettings.uniqueID, data: nil) }
    }

    private func finish(_ id: Int64, data: Data?) {
        Self.queue.async { [self] in
            guard let job = pending, job.id == id else { return }
            pending = nil
            if !job.window.barcode { session.stopRunning() }
            DispatchQueue.global(qos: .userInitiated).async {
                let result = data.map { job.window.barcode ? job.window.read($0) : .image($0) } ?? .unreadable
                Task { @MainActor in job.completion(result) }
            }
        }
    }
}

struct DirectionScanPreview: UIViewRepresentable {
    let camera: DirectionScanCamera
    @Binding var angle: CGFloat
    let onPreviewing: @MainActor () -> Void

    final class Surface: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var preview: AVCaptureVideoPreviewLayer? { layer as? AVCaptureVideoPreviewLayer }
        var onAngle: ((CGFloat) -> Void)?
        var onPreviewing: (@MainActor () -> Void)?
        private var probe: Task<Void, Never>?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            probePreview()
        }

        func probePreview() {
            stopProbe()
            guard window != nil else { return }
            // Only observe AVFoundation's rendering state, never the camera's pixel buffers.
            probe = Task { @MainActor [weak self] in
                while !Task.isCancelled {
                    guard let self, self.window != nil else { return }
                    if self.preview?.isPreviewing == true, !self.bounds.isEmpty {
                        self.onPreviewing?()
                        return
                    }
                    do { try await Task.sleep(for: .milliseconds(100)) } catch { return }
                }
            }
        }

        func stopProbe() {
            probe?.cancel()
            probe = nil
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            guard let connection = preview?.connection else { return }
            let angle: CGFloat = switch window?.windowScene?.effectiveGeometry.interfaceOrientation {
            case .landscapeRight: 0
            case .landscapeLeft: 180
            case .portraitUpsideDown: 270
            default: 90
            }
            if connection.isVideoRotationAngleSupported(angle) {
                connection.videoRotationAngle = angle
                onAngle?(angle)
            }
        }
    }

    func makeUIView(context: Context) -> Surface {
        let view = Surface()
        view.preview?.videoGravity = .resizeAspectFill
        view.preview?.session = camera.session
        view.onAngle = { value in DispatchQueue.main.async { angle = value } }
        view.onPreviewing = onPreviewing
        return view
    }

    func updateUIView(_ uiView: Surface, context: Context) {
        uiView.onPreviewing = onPreviewing
        if uiView.preview?.session !== camera.session {
            uiView.preview?.session = camera.session
            uiView.probePreview()
        }
        uiView.setNeedsLayout()
    }

    static func dismantleUIView(_ uiView: Surface, coordinator: ()) {
        uiView.stopProbe()
        uiView.onPreviewing = nil
        uiView.onAngle = nil
        uiView.preview?.session = nil
    }
}
