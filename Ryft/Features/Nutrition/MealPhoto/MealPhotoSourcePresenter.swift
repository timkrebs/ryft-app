import PhotosUI
import SwiftUI

enum MealPhotoSourceImage {
    case camera(MealPhotoCamera.Capture)
    case library(Data)
}

/// The same source chooser opens from the picker and over an outcome that offers another photo.
struct MealPhotoSourcePresenter: ViewModifier {
    @Binding var isPresented: Bool
    let selected: (MealPhotoSourceImage) -> Void
    let cameraRefused: () -> Void

    @State private var showsCamera = false
    @State private var showsLibrary = false
    @State private var pickedItem: PhotosPickerItem?
    @State private var capture: MealPhotoCamera.Capture?
    @Environment(\.appEnvironment) private var env

    func body(content: Content) -> some View {
        content
            .confirmationDialog("Log from a photo", isPresented: $isPresented, titleVisibility: .hidden) {
                if MealPhotoCamera.available {
                    Button("Take photo") { Task { await takePhoto() } }
                }
                Button("Choose from library") { showsLibrary = true }
                Button("Cancel", role: .cancel) {}
            }
            .photosPicker(isPresented: $showsLibrary, selection: $pickedItem, matching: .images)
            .task(id: pickedItem) {
                guard let pickedItem else { return }
                let bytes = try? await Self.load(pickedItem)
                guard !Task.isCancelled else { return }
                selected(.library(bytes ?? Data()))
                self.pickedItem = nil
            }
            .fullScreenCover(isPresented: $showsCamera, onDismiss: {
                if let capture { selected(.camera(capture)) }
                capture = nil
            }) {
                if MealPhotoCamera.available {
                    MealPhotoCamera { capture in
                        self.capture = capture
                        showsCamera = false
                    }
                    .ignoresSafeArea()
                }
            }
    }

    private func takePhoto() async {
        let binding = AccountBinding(env)
        let granted = await MealPhotoCamera.requestAccess()
        guard binding.isCurrent(in: env) else { return }
        if granted { showsCamera = true }
        else { cameraRefused() }
    }

    @concurrent
    private static func load(_ item: PhotosPickerItem) async throws -> Data? {
        try await item.loadTransferable(type: Data.self)
    }

    static var cameraFailure: String {
        String(localized: "Allow camera access in Settings, or choose a photo from your library.")
    }
}
