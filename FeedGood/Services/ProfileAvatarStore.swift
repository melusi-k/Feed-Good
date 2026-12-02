import Foundation
import SwiftData

/// Persists the single personal avatar record (#188). Every write saves the
/// whole context; a failed save rolls back, so previously stored bytes
/// survive any failure.
@MainActor
enum ProfileAvatarStore {
    static let recordID = UUID(uuidString: "7E5A9B1C-3F0E-4D2A-9B6C-1D2E3F4A5B6C")!

    static func current(context: ModelContext) throws -> UserProfileAvatar? {
        try context.fetch(FetchDescriptor<UserProfileAvatar>()).first
    }

    /// Saves a new avatar, replacing any existing one with the same stable
    /// identity. Callers prepare image data first; a failed preparation never
    /// reaches this point, so a bad image cannot overwrite a good one.
    static func save(imageData: Data, context: ModelContext) throws {
        if let existing = try current(context: context) {
            existing.imageData = imageData
            existing.updatedAt = .now
        } else {
            context.insert(UserProfileAvatar(imageData: imageData))
        }
        do { try context.save() }
        catch { context.rollback(); throw error }
    }

    static func remove(context: ModelContext) throws {
        guard let existing = try current(context: context) else { return }
        context.delete(existing)
        do { try context.save() }
        catch { context.rollback(); throw error }
    }
}
