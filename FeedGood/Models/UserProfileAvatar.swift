import Foundation
import SwiftData

/// The user's personal profile picture for the shared Garden Profile (#188).
/// Deliberately independent of Plant, JournalEntry and every care model: it is
/// not plant-owned media, and the versioned garden archive does not carry it.
/// Local only: no account, sync or upload.
@Model
final class UserProfileAvatar {
    /// Stable identity for the single avatar record.
    var id: UUID = UUID()
    /// Square-cropped, downsampled JPEG, bounded by ProfileAvatarService.
    @Attribute(.externalStorage) var imageData: Data = Data()
    var updatedAt: Date = Date.now

    init(id: UUID = ProfileAvatarStore.recordID, imageData: Data, updatedAt: Date = .now) {
        self.id = id
        self.imageData = imageData
        self.updatedAt = updatedAt
    }
}
