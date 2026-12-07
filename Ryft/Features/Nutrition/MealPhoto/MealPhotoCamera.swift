import AVFoundation
import ImageIO
import SwiftUI
import UIKit

struct MealPhotoCamera: UIViewControllerRepresentable {
    struct Capture {
        let image: CGImage
        let orientation: CGImagePropertyOrientation

        init?(_ photo: UIImage) {
            guard let image = photo.cgImage else { return nil }
            self.image = image
            orientation = switch photo.imageOrientation {
            case .up: .up
            case .down: .down
            case .left: .left
            case .right: .right
            case .upMirrored: .upMirrored
            case .downMirrored: .downMirrored
            case .leftMirrored: .leftMirrored
            case .rightMirrored: .rightMirrored
            @unknown default: .up
            }
        }
    }

    let finished: (Capture?) -> Void

    static var available: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }

    static func requestAccess() async -> Bool {
        guard available else { return false }
        return await AVCaptureDevice.requestAccess(for: .video)
    }

    func makeCoordinator() -> Coordinator { Coordinator(finished: finished) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        if Self.available { picker.sourceType = .camera }
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let finished: (Capture?) -> Void

        init(finished: @escaping (Capture?) -> Void) { self.finished = finished }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            finished((info[.originalImage] as? UIImage).flatMap(Capture.init))
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { finished(nil) }
    }
}
