import SwiftUI

/// Square crop and positioning preview for the personal avatar (#188). Drag
/// to position, pinch to zoom; the saved result is always square and shown as
/// a circle. Cancel leaves the previously saved picture untouched.
struct AvatarCropView: View {
    let image: UIImage
    let onSave: (AvatarCrop, CGFloat) -> Void
    let onCancel: () -> Void

    @State private var scale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var lastScale: CGFloat = 1
    @State private var lastOffset: CGSize = .zero

    private let viewport: CGFloat = 280

    private var crop: AvatarCrop { AvatarCrop(scale: scale, offset: offset) }

    private var displaySize: CGSize {
        let fillScale = max(viewport / image.size.width, viewport / image.size.height)
        return CGSize(width: image.size.width * fillScale * scale, height: image.size.height * fillScale * scale)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                ZStack {
                    Image(uiImage: image)
                        .resizable()
                        .frame(width: displaySize.width, height: displaySize.height)
                        .offset(offset)
                }
                .frame(width: viewport, height: viewport)
                .clipped()
                .overlay(
                    Circle()
                        .stroke(.white.opacity(0.9), lineWidth: 2)
                        .allowsHitTesting(false)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 0)
                        .stroke(FeedGoodTheme.muted.opacity(0.4), lineWidth: 1)
                        .allowsHitTesting(false)
                )
                .gesture(drag)
                .gesture(magnify)
                .accessibilityIdentifier("profile.avatar.crop.preview")

                Text("Drag to position and pinch to zoom. Your picture is saved as a square and shown as a circle.")
                    .font(.footnote)
                    .foregroundStyle(FeedGoodTheme.muted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(FeedGoodTheme.background)
            .navigationTitle("Position picture")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { onCancel() }
                        .accessibilityIdentifier("profile.avatar.crop.cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { onSave(crop, viewport) }
                        .accessibilityIdentifier("profile.avatar.crop.save")
                }
            }
        }
    }

    private var drag: some Gesture {
        DragGesture()
            .onChanged { value in
                let proposed = CGSize(
                    width: lastOffset.width + value.translation.width,
                    height: lastOffset.height + value.translation.height
                )
                offset = AvatarCrop(scale: scale, offset: proposed).clampedOffset(imageSize: image.size, viewport: viewport)
            }
            .onEnded { _ in lastOffset = offset }
    }

    private var magnify: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                scale = min(max(lastScale * value.magnification, 1), 5)
                offset = crop.clampedOffset(imageSize: image.size, viewport: viewport)
            }
            .onEnded { _ in
                lastScale = scale
                lastOffset = offset
            }
    }
}
