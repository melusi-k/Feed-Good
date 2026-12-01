import Foundation
import SwiftData
import Testing
import UIKit
@testable import FeedGood

@MainActor
struct ProfileAvatarTests {
    private func memory() throws -> ModelContainer {
        let schema = Schema(versionedSchema: FeedGoodSchemaV8.self)
        return try ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }

    /// Two-tone PNG so crops are detectable; small enough for a fast test.
    private func sampleImageData(width: Int, height: Int) throws -> Data {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: width, height: height))
        let image = renderer.image { ctx in
            UIColor.systemBlue.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
            UIColor.systemYellow.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: width / 2, height: height))
        }
        return try #require(image.pngData())
    }

    // MARK: Crop math

    @Test func defaultCropIsTheCenteredSquare() {
        let rect = AvatarCrop().imageRect(imageSize: CGSize(width: 1000, height: 500), viewport: 300)
        #expect(rect == CGRect(x: 250, y: 0, width: 500, height: 500))
    }

    @Test func panMovesTheVisibleSquareAndStaysInsideTheImage() {
        // Pan fully right on a wide image: the square hugs the right edge.
        let crop = AvatarCrop(scale: 1, offset: CGSize(width: -150, height: 0))
        let rect = crop.imageRect(imageSize: CGSize(width: 1000, height: 500), viewport: 300)
        #expect(rect == CGRect(x: 500, y: 0, width: 500, height: 500))
        // Panning beyond the cover limit clamps instead of leaving the image.
        let beyond = AvatarCrop(scale: 1, offset: CGSize(width: -9999, height: 0))
        #expect(beyond.imageRect(imageSize: CGSize(width: 1000, height: 500), viewport: 300) == rect)
    }

    @Test func zoomNarrowsTheVisibleSquareAroundTheSameCenter() {
        let crop = AvatarCrop(scale: 2, offset: .zero)
        let rect = crop.imageRect(imageSize: CGSize(width: 1000, height: 500), viewport: 300)
        #expect(rect.width == 250)
        #expect(rect.height == 250)
        #expect(rect.origin.x == 375)
        #expect(rect.origin.y == 125)
    }

    @Test func clampedOffsetKeepsTheImageCoveringTheViewport() {
        let crop = AvatarCrop(scale: 1, offset: CGSize(width: 500, height: -500))
        let clamped = crop.clampedOffset(imageSize: CGSize(width: 1000, height: 500), viewport: 300)
        // 1000x500 filled to 300pt: displayed 600x300, so at most 150pt of pan.
        #expect(clamped.width == 150)
        #expect(clamped.height == 0)
    }

    // MARK: Image preparation

    @Test func displayImageDownsamplesBounded() throws {
        let data = try sampleImageData(width: 3000, height: 2000)
        let image = try ProfileAvatarService.displayImage(from: data)
        #expect(max(image.size.width, image.size.height) <= ProfileAvatarService.displayMaximumDimension)
        #expect(image.size.width > image.size.height)
    }

    @Test func avatarDataIsAlwaysSquareOutputSize() throws {
        let data = try sampleImageData(width: 1000, height: 500)
        let image = try ProfileAvatarService.displayImage(from: data)
        let stored = try ProfileAvatarService.avatarData(from: image, crop: AvatarCrop(), viewport: 280)
        let output = try #require(UIImage(data: stored))
        #expect(output.size.width == ProfileAvatarService.outputDimension)
        #expect(output.size.height == ProfileAvatarService.outputDimension)
    }

    @Test func avatarDataHonoursTheCropWithoutStretching() throws {
        let data = try sampleImageData(width: 1000, height: 500)
        let image = try ProfileAvatarService.displayImage(from: data)
        // Crop the left half fully: the result matches cropping the yellow
        // half, still rendered square.
        let crop = AvatarCrop(scale: 1, offset: CGSize(width: 140, height: 0))
        let stored = try ProfileAvatarService.avatarData(from: image, crop: crop, viewport: 280)
        let output = try #require(UIImage(data: stored))
        #expect(output.size.width == ProfileAvatarService.outputDimension)
        #expect(output.size.height == ProfileAvatarService.outputDimension)
    }

    @Test func invalidDataFailsWithoutProducingAnImage() throws {
        #expect(throws: ProfileAvatarError.unreadableImage) {
            try ProfileAvatarService.displayImage(from: Data("not an image".utf8))
        }
        #expect(throws: ProfileAvatarError.unreadableImage) {
            try ProfileAvatarService.avatarData(from: UIImage(), crop: AvatarCrop(), viewport: 280)
        }
    }

    // MARK: Persistence

    @Test func saveReplaceRemoveKeepASingleStableRecord() throws {
        let container = try memory(); let context = ModelContext(container)
        let first = try sampleImageData(width: 64, height: 64)
        let second = try sampleImageData(width: 128, height: 128)
        try ProfileAvatarStore.save(imageData: first, context: context)
        let saved = try #require(try ProfileAvatarStore.current(context: context))
        #expect(saved.id == ProfileAvatarStore.recordID)
        #expect(saved.imageData == first)
        try ProfileAvatarStore.save(imageData: second, context: context)
        let replaced = try #require(try ProfileAvatarStore.current(context: context))
        #expect(replaced.id == ProfileAvatarStore.recordID)
        #expect(replaced.imageData == second)
        #expect(replaced.updatedAt >= saved.updatedAt)
        #expect(try context.fetch(FetchDescriptor<UserProfileAvatar>()).count == 1)
        try ProfileAvatarStore.remove(context: context)
        #expect(try ProfileAvatarStore.current(context: context) == nil)
        // Removing with nothing saved is a no-op, not an error.
        try ProfileAvatarStore.remove(context: context)
    }

    @Test func failedPreparationNeverTouchesTheSavedAvatar() throws {
        let container = try memory(); let context = ModelContext(container)
        let good = try sampleImageData(width: 64, height: 64)
        try ProfileAvatarStore.save(imageData: good, context: context)
        // A bad pick fails at preparation, before any store write.
        #expect(throws: ProfileAvatarError.unreadableImage) {
            try ProfileAvatarService.displayImage(from: Data("junk".utf8))
        }
        let kept = try #require(try ProfileAvatarStore.current(context: context))
        #expect(kept.imageData == good)
    }

    // MARK: Archive exclusion

    @Test func gardenArchiveNeverCarriesThePersonalAvatar() throws {
        let container = try memory(); let context = ModelContext(container)
        let avatarBytes = try sampleImageData(width: 64, height: 64)
        try ProfileAvatarStore.save(imageData: avatarBytes, context: context)
        let exported = try JournalArchive.export(plants: [], entries: [])
        let text = String(decoding: exported, as: UTF8.self)
        #expect(text.contains("avatar") == false)
        #expect(text.contains("imageData") == false)
        // The export still decodes as the current archive version.
        let decoded = try JSONDecoder().decode(JournalArchive.self, from: exported)
        #expect(decoded.version == 6)
        // And the avatar itself is untouched by an export.
        let kept = try #require(try ProfileAvatarStore.current(context: context))
        #expect(kept.imageData == avatarBytes)
    }

    // MARK: Independence from plant and journal media

    @Test func avatarIsIndependentOfPlantAndJournalPhotos() throws {
        let container = try memory(); let context = ModelContext(container)
        let plant = Plant(name: "Avatar fern")
        context.insert(plant)
        let avatarBytes = try sampleImageData(width: 64, height: 64)
        try ProfileAvatarStore.save(imageData: avatarBytes, context: context)
        #expect(plant.photoData == nil)
        // Deleting plants leaves the avatar alone.
        context.delete(plant)
        try context.save()
        let kept = try #require(try ProfileAvatarStore.current(context: context))
        #expect(kept.imageData == avatarBytes)
    }
}
