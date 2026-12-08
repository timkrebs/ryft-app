import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

enum MealPhotoSourceImage {
    case camera(MealPhotoCamera.Capture)
    case library(Data)
}

/// The same source chooser opens from the picker and over an outcome that offers another photo.
struct MealPhotoSourcePresenter: ViewModifier {
    @Binding var isPresented: Bool
    let authorize: () async -> UUID?
    let selected: (MealPhotoSourceImage, UUID) -> Void
    let cameraRefused: () -> Void
    var abandoned: () -> Void = {}
    var libraryFinished: (_ hasSelection: Bool) -> Void = { _ in }

    @State private var showsCamera = false
    @State private var showsLibrary = false
    @State private var libraryItem: NSItemProvider?
    @State private var loadsLibraryItem = false
    @State private var capture: MealPhotoCamera.Capture?
    @State private var authorizedSource: UUID?
    @State private var authorizing = false
    @State private var choseSource = false
    @Environment(\.appEnvironment) private var env

    func body(content: Content) -> some View {
        content
            .confirmationDialog("Log from a photo", isPresented: $isPresented, titleVisibility: .hidden) {
                if MealPhotoCamera.available {
                    Button("Take photo") { chooseSource(camera: true) }
                }
                Button("Choose from library") { chooseSource(camera: false) }
                Button("Cancel", role: .cancel) {}
            }
            .onChange(of: isPresented) { _, open in
                if open { choseSource = false }
                else if !choseSource { abandoned() }
            }
            .sheet(isPresented: $showsLibrary, onDismiss: libraryDismissed) {
                MealPhotoLibraryPicker { item in
                    libraryItem = item
                    showsLibrary = false
                }
                .ignoresSafeArea()
                .presentedRoot()
            }
            .task(id: loadsLibraryItem) {
                guard loadsLibraryItem, let libraryItem, let authorizedSource else { return }
                let bytes = await libraryItem.loadImageData()
                guard !Task.isCancelled else { return }
                selected(.library(bytes ?? Data()), authorizedSource)
                self.authorizedSource = nil
                self.libraryItem = nil
                loadsLibraryItem = false
            }
            .fullScreenCover(isPresented: $showsCamera, onDismiss: {
                if let capture, let authorizedSource { selected(.camera(capture), authorizedSource) }
                else if authorizedSource != nil { abandoned() }
                authorizedSource = nil
                capture = nil
            }) {
                if MealPhotoCamera.available {
                    Self.cameraContent(MealPhotoCamera { capture in
                        self.capture = capture
                        showsCamera = false
                    })
                    .presentedRoot()
                }
            }
    }

    static func cameraContent(_ camera: some View) -> some View {
        camera.ignoresSafeArea().modifier(MealPhotoPrivacyCover())
    }

    private func chooseSource(camera: Bool) {
        guard !authorizing, !showsLibrary, !showsCamera, libraryItem == nil else { return }
        choseSource = true
        authorizing = true
        Task { await openSource(camera: camera) }
    }

    private func openSource(camera: Bool) async {
        defer { authorizing = false }
        let binding = AccountBinding(env)
        if camera, !(await MealPhotoCamera.requestAccess()) {
            if binding.isCurrent(in: env) {
                cameraRefused()
                abandoned()
            }
            return
        }
        guard binding.isCurrent(in: env) else { return }
        guard let source = await authorize(), binding.isCurrent(in: env), !Task.isCancelled else { return }
        authorizedSource = source
        if camera { showsCamera = true }
        else { showsLibrary = true }
    }

    private func libraryDismissed() {
        guard authorizedSource != nil else { return }
        // The delegate stores the result before closing the sheet. Loading the selected bytes can finish later.
        libraryFinished(libraryItem != nil)
        if libraryItem == nil { authorizedSource = nil }
        else { loadsLibraryItem = true }
    }

    static var cameraFailure: String {
        String(localized: "Allow camera access in Settings, or choose a photo from your library.")
    }
}

private struct MealPhotoLibraryPicker: UIViewControllerRepresentable {
    let finished: (NSItemProvider?) -> Void

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration(photoLibrary: .shared())
        configuration.filter = .images
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ picker: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(finished: finished) }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let finished: (NSItemProvider?) -> Void

        init(finished: @escaping (NSItemProvider?) -> Void) { self.finished = finished }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            finished(results.first?.itemProvider)
        }
    }
}

private extension NSItemProvider {
    func loadImageData() async -> Data? {
        await withCheckedContinuation { continuation in
            _ = loadDataRepresentation(for: .image) { data, _ in continuation.resume(returning: data) }
        }
    }
}
