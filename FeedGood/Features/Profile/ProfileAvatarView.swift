import AVFoundation
import PhotosUI
import SwiftData
import SwiftUI

/// The personal profile picture on the Garden Profile (#188): the saved
/// avatar when one exists, the neutral default symbol otherwise, and the
/// source actions (Photos, camera, remove). Camera access is requested only
/// from the explicit capture action, never when Profile opens. Every
/// cancellation or failure leaves the previously saved picture untouched.
struct ProfileAvatarView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Query private var avatars: [UserProfileAvatar]
    @ScaledMetric(relativeTo: .largeTitle) private var portraitSize = 84

    @State private var photosItem: PhotosPickerItem?
    @State private var sourceImage: UIImage?
    @State private var showCamera = false
    @State private var showCameraDenied = false
    @State private var confirmRemove = false
    /// Monotonic token so a slow Photos transfer can never overwrite a newer pick.
    @State private var loadGeneration = 0
    @State private var errorMessage: String?

    private var avatar: UserProfileAvatar? { avatars.first }

    var body: some View {
        VStack(spacing: 8) {
            avatarImage
            Menu {
                PhotosPicker(selection: $photosItem, matching: .images) {
                    Label("Choose from Photos", systemImage: "photo.on.rectangle")
                }
                .accessibilityIdentifier("profile.avatar.choosePhotos")
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button { takePhotoTapped() } label: {
                        Label("Take photo", systemImage: "camera")
                    }
                    .accessibilityIdentifier("profile.avatar.takePhoto")
                }
                if avatar != nil {
                    Button(role: .destructive) { confirmRemove = true } label: {
                        Label("Remove picture", systemImage: "trash")
                    }
                    .accessibilityIdentifier("profile.avatar.remove")
                }
            } label: {
                // A bare subheadline line is far under the 44pt minimum hit region the
                // accessibility audit (and Apple's guidance) requires for a control.
                Text(avatar == nil ? "Add profile picture" : "Change profile picture")
                    .font(.subheadline)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityIdentifier("profile.avatar.menu")
        }
        .onChange(of: photosItem) { _, item in loadPicked(item) }
        // iOS 26 renders a confirmationDialog as a popover whose rows nest every
        // action twice in the accessibility tree under the same identifier (and
        // never render .cancel-role actions). A small sheet keeps exactly one
        // accessible element per action and keeps Cancel visible; swiping it
        // away cancels too, so the saved picture is always kept unless Remove
        // is tapped.
        .sheet(isPresented: $confirmRemove) {
            ScrollView {
                VStack(spacing: 16) {
                    Text("Remove profile picture?")
                        .font(.headline)
                    Text("The picture is deleted from this device. This cannot be undone.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button(role: .destructive) {
                        confirmRemove = false
                        removeAvatar()
                    } label: {
                        Text("Remove picture")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .accessibilityIdentifier("profile.avatar.remove.confirm")
                    Button("Cancel") { confirmRemove = false }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("profile.avatar.remove.cancel")
                }
                .padding()
            }
            .presentationDetents([.height(280)])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showCamera) {
            CameraPicker(
                onCapture: { data in
                    showCamera = false
                    prepareSource(from: data)
                },
                onCancel: { showCamera = false }
            )
            .ignoresSafeArea()
        }
        .sheet(isPresented: Binding(get: { sourceImage != nil }, set: { if $0 == false { sourceImage = nil } })) {
            if let image = sourceImage {
                AvatarCropView(
                    image: image,
                    onSave: { crop, viewport in saveAvatar(from: image, crop: crop, viewport: viewport) },
                    onCancel: { sourceImage = nil }
                )
            }
        }
        .alert("Camera access is off", isPresented: $showCameraDenied) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .accessibilityIdentifier("profile.avatar.cameraDenied.settings")
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Feed Good uses the camera only when you take a profile picture. You can allow it in Settings, or choose from Photos instead.")
        }
        .alert("Profile picture", isPresented: Binding(get: { errorMessage != nil }, set: { if $0 == false { errorMessage = nil } })) {
            Button("OK") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("profile.avatar")
    }

    private var avatarImage: some View {
        Group {
            if let data = avatar?.imageData, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: portraitSize, height: portraitSize)
                    .clipShape(Circle())
                    .accessibilityLabel("Your profile picture")
                    .accessibilityIdentifier("profile.avatar.image")
            } else {
                Image(systemName: "person.crop.circle")
                    .font(.system(size: portraitSize, weight: .regular))
                    .foregroundStyle(FeedGoodTheme.leaf)
                    .accessibilityHidden(true)
            }
        }
    }

    private func takePhotoTapped() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .denied, .restricted:
            showCameraDenied = true
        default:
            // .notDetermined prompts on picker presentation; .authorized opens.
            showCamera = true
        }
    }

    private func loadPicked(_ item: PhotosPickerItem?) {
        guard let item else { return }
        loadGeneration += 1
        let generation = loadGeneration
        Task {
            do {
                guard let data = try await item.loadTransferable(type: Data.self) else {
                    await MainActor.run {
                        guard generation == loadGeneration else { return }
                        photosItem = nil
                    }
                    return
                }
                let image = try ProfileAvatarService.displayImage(from: data)
                await MainActor.run {
                    // A newer pick started while this transfer was in flight:
                    // its result wins, this stale one is dropped.
                    guard generation == loadGeneration else { return }
                    photosItem = nil
                    sourceImage = image
                }
            } catch {
                await MainActor.run {
                    guard generation == loadGeneration else { return }
                    photosItem = nil
                    errorMessage = "That image couldn't be used. Your current picture is unchanged. Try another image."
                }
            }
        }
    }

    private func prepareSource(from data: Data) {
        do {
            sourceImage = try ProfileAvatarService.displayImage(from: data)
        } catch {
            errorMessage = "That photo couldn't be used. Your current picture is unchanged. Try again."
        }
    }

    private func saveAvatar(from image: UIImage, crop: AvatarCrop, viewport: CGFloat) {
        do {
            let data = try ProfileAvatarService.avatarData(from: image, crop: crop, viewport: viewport)
            try ProfileAvatarStore.save(imageData: data, context: context)
            sourceImage = nil
        } catch {
            errorMessage = "That picture couldn't be saved. Your previous picture is unchanged. Try again."
        }
    }

    private func removeAvatar() {
        do { try ProfileAvatarStore.remove(context: context) }
        catch { errorMessage = "The picture couldn't be removed. It has been kept. Try again." }
    }
}
