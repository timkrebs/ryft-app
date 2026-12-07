import PhotosUI
import SwiftUI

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

    @State private var showsCamera = false
    @State private var showsLibrary = false
    @State private var pickedItem: PhotosPickerItem?
    @State private var capture: MealPhotoCamera.Capture?
    @State private var authorizedSource: UUID?
    @State private var authorizing = false
    @Environment(\.appEnvironment) private var env

    func body(content: Content) -> some View {
        content
            .confirmationDialog("Log from a photo", isPresented: $isPresented, titleVisibility: .hidden) {
                if MealPhotoCamera.available {
                    Button("Take photo") { Task { await openSource(camera: true) } }
                }
                Button("Choose from library") { Task { await openSource(camera: false) } }
                Button("Cancel", role: .cancel) {}
            }
            .photosPicker(isPresented: $showsLibrary, selection: $pickedItem, matching: .images)
            .task(id: pickedItem) {
                guard let pickedItem, let authorizedSource else { return }
                let bytes = try? await Self.load(pickedItem)
                guard !Task.isCancelled else { return }
                selected(.library(bytes ?? Data()), authorizedSource)
                self.authorizedSource = nil
                self.pickedItem = nil
            }
            .fullScreenCover(isPresented: $showsCamera, onDismiss: {
                if let capture, let authorizedSource { selected(.camera(capture), authorizedSource) }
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

    private func openSource(camera: Bool) async {
        guard !authorizing, !showsLibrary, !showsCamera, pickedItem == nil else { return }
        authorizing = true
        defer { authorizing = false }
        let binding = AccountBinding(env)
        if camera, !(await MealPhotoCamera.requestAccess()) {
            if binding.isCurrent(in: env) { cameraRefused() }
            return
        }
        guard binding.isCurrent(in: env) else { return }
        guard let source = await authorize(), binding.isCurrent(in: env), !Task.isCancelled else { return }
        authorizedSource = source
        if camera { showsCamera = true }
        else { showsLibrary = true }
    }

    @concurrent
    private static func load(_ item: PhotosPickerItem) async throws -> Data? {
        try await item.loadTransferable(type: Data.self)
    }

    static var cameraFailure: String {
        String(localized: "Allow camera access in Settings, or choose a photo from your library.")
    }
}
