@preconcurrency import AVFoundation
import ImageIO
import SwiftUI
import Synchronization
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

/// A queued camera start can outlive its view. Cancel synchronously, including
/// while another session is blocking the shared queue. Never lock across AV calls.
final class DirectionScanLifetime: Sendable {
    private enum State { case idle, started, stopped }
    private let state = Mutex<State>(.idle)
    var stopped: Bool { state.withLock { $0 == .stopped } }

    func stop() { state.withLock { $0 = .stopped } }

    func start(on queue: DispatchQueue, run: @escaping @Sendable () -> Void,
               stopIfRunning: @escaping @Sendable () -> Void) {
        queue.async { [self] in
            let allowed = state.withLock { value in
                guard value == .idle else { return false }
                value = .started
                return true
            }
            guard allowed else { return }
            run()
            if stopped { stopIfRunning() }
        }
    }
}

/// No video frames leave the preview. Only an explicit shutter action produces a still.
/// Session mutations and the pending capture live on one serial queue, including across mode switches.
final class DirectionScanCamera: NSObject, AVCapturePhotoCaptureDelegate, @unchecked Sendable {
    private static let queue = DispatchQueue(label: "ryft.nutrition.camera", qos: .userInitiated)
    private let output = AVCapturePhotoOutput()
    let session = AVCaptureSession()
    private typealias Completion = @MainActor @Sendable (DirectionScanResult) -> Void
    private var pending: (id: Int64, window: DirectionScanWindow, completion: Completion)?

    private let lifetime = DirectionScanLifetime()

    // Construct the AV objects and discover the rear camera off the main actor.
    // Configure before binding the preview, then start only once the layer is attached.
    static func prepare(barcode: Bool) async -> DirectionScanCamera? {
        await withCheckedContinuation { continuation in
            queue.async {
                let camera = DirectionScanCamera()
                continuation.resume(returning: camera.configure(barcode: barcode) ? camera : nil)
            }
        }
    }

    private func configure(barcode: Bool) -> Bool {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device), session.canAddInput(input) else { return false }
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.addInput(input)
        // The narrow barcode window needs detail, but not a full-resolution meal photo.
        if barcode, session.canSetSessionPreset(.hd1920x1080) {
            session.sessionPreset = .hd1920x1080
        } else if session.canSetSessionPreset(.photo) {
            session.sessionPreset = .photo
        }
        guard session.canAddOutput(output) else { return false }
        session.addOutput(output)
        if barcode { output.maxPhotoQualityPrioritization = .speed }
        return true
    }

    func start() {
        lifetime.start(on: Self.queue, run: { [self] in
            session.startRunning()
        }, stopIfRunning: { [self] in
            stopIfRunning()
        })
    }

    private func stopIfRunning() {
        if session.isRunning { session.stopRunning() }
    }

    func stop() {
        lifetime.stop()
        Self.queue.async { [self] in
            pending = nil
            stopIfRunning()
        }
    }

    func capture(window: DirectionScanWindow, angle: CGFloat,
                 completion: @escaping @MainActor @Sendable (DirectionScanResult) -> Void) {
        Self.queue.async { [self] in
            guard !lifetime.stopped else { return }
            guard pending == nil, session.isRunning, let connection = output.connection(with: .video),
                  connection.isActive, connection.isVideoRotationAngleSupported(angle) else {
                Task { @MainActor in completion(.unreadable) }
                return
            }
            connection.videoRotationAngle = angle
            let settings = AVCapturePhotoSettings()
            if window.barcode { settings.photoQualityPrioritization = .speed }
            guard !lifetime.stopped else { return }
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
            guard !lifetime.stopped, let job = pending, job.id == id else { return }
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
    let rendering: (Bool) -> Void

    final class Surface: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var preview: AVCaptureVideoPreviewLayer? { layer as? AVCaptureVideoPreviewLayer }
        var onAngle: ((CGFloat) -> Void)?
        var observation: NSKeyValueObservation?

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
                if connection.videoRotationAngle != angle { connection.videoRotationAngle = angle }
                onAngle?(angle)
            }
        }
    }

    func makeUIView(context: Context) -> Surface {
        let view = Surface()
        view.preview?.videoGravity = .resizeAspectFill
        view.onAngle = { value in
            DispatchQueue.main.async {
                if angle != value { angle = value }
            }
        }
        view.preview?.session = camera.session
        view.observation = view.preview?.observe(\.isPreviewing, options: [.initial, .new]) { [weak view] _, _ in
            Task { @MainActor in
                guard let view, view.observation != nil, let layer = view.preview else { return }
                rendering(layer.isPreviewing)
            }
        }
        camera.start()
        return view
    }

    static func dismantleUIView(_ uiView: Surface, coordinator: ()) {
        uiView.observation?.invalidate()
        uiView.observation = nil
        uiView.onAngle = nil
        uiView.preview?.session = nil
    }

    func updateUIView(_ uiView: Surface, context: Context) { uiView.setNeedsLayout() }
}
