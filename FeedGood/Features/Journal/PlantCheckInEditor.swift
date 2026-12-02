import SwiftUI
import SwiftData
import PhotosUI
import UIKit

/// Structured observation capture. This is deliberately separate from JournalEditor:
/// a check-in is not a free-form journal entry or a care completion.
struct PlantCheckInEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let plant: Plant
    var checkIn: PlantCheckIn?

    @State private var draft = PlantCheckInDraft()
    @State private var photoItem: PhotosPickerItem?
    @State private var importingPhoto = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Plant") {
                    Label(plant.name, systemImage: "leaf")
                    if plant.archivedAt != nil {
                        Text("Archived plants keep their existing check-ins, but can't receive new ones.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("What did you notice?") {
                    DatePicker("Observation date", selection: $draft.observedAt, displayedComponents: [.date, .hourAndMinute])
                    ForEach(PlantCheckInSign.allCases) { sign in
                        // A plain row button, not Toggle: on iOS 26 a Form Toggle exposes a
                        // row-wide Switch whose synthesized (and label-area) taps never reach
                        // the control, so the sign stayed off and Save stayed disabled.
                        Button {
                            toggleSign(sign)
                        } label: {
                            HStack {
                                Text(sign.title)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: draft.signs.contains(sign) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(draft.signs.contains(sign) ? Color.accentColor : Color.secondary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("checkIn.sign.\(sign.rawValue)")
                        .accessibilityAddTraits(draft.signs.contains(sign) ? .isSelected : [])
                    }
                    Text("Choose the signs you can observe. This records what you noticed; it does not diagnose the plant.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("A little more context") {
                    TextField("Optional note", text: $draft.note, axis: .vertical)
                        .lineLimit(3...8)
                        .accessibilityIdentifier("checkIn.note")
                }

                Section("Photo (optional)") {
                    if let photo = draft.photoData {
                        PlantPhotoView(photoData: photo)
                            .frame(height: 180)
                            .clipped()
                    }
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Text(draft.photoData == nil ? "Add photo" : "Replace photo")
                    }
                    .disabled(importingPhoto)
                    .accessibilityIdentifier("checkIn.photo")
                    if draft.photoData != nil {
                        Button("Remove photo", role: .destructive) {
                            draft.photoData = nil
                            photoItem = nil
                        }
                    }
                    if importingPhoto { ProgressView("Preparing photo") }
                    Text("Photos are resized and stored on this device. They are private evidence for your own record, not analysed.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                            .accessibilityIdentifier("checkIn.error")
                    }
                }
            }
            .feedGoodHeader(checkIn == nil ? "New plant check-in" : "Edit plant check-in")
            .interactiveDismissDisabled(importingPhoto)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.disabled(importingPhoto)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(!draft.isValid || importingPhoto || plant.archivedAt != nil && checkIn == nil)
                        .accessibilityIdentifier("checkIn.save")
                }
            }
            .onAppear {
                if let checkIn {
                    // Unknown future sign IDs remain visible in the story as a neutral
                    // label. Do not offer an edit that would silently discard them.
                    draft = PlantCheckInDraft(
                        observedAt: checkIn.observedAt,
                        signs: checkIn.signs,
                        note: checkIn.note,
                        photoData: checkIn.photoData
                    )
                }
            }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                importingPhoto = true
                Task { @MainActor in
                    defer { importingPhoto = false }
                    do {
                        guard let data = try await item.loadTransferable(type: Data.self) else {
                            throw PlantPhotoError.unreadableImage
                        }
                        draft.photoData = try PlantPhotoService.prepareForStorage(data)
                    } catch {
                        errorMessage = "Couldn't use that photo. Your previous photo is kept. Try another."
                    }
                }
            }
        }
    }

    private func toggleSign(_ sign: PlantCheckInSign) {
        let selected = !draft.signs.contains(sign)
        if sign == .notSure {
            draft.signs = selected ? [.notSure] : []
        } else if selected {
            draft.signs.removeAll { $0 == .notSure }
            if !draft.signs.contains(sign) { draft.signs.append(sign) }
        } else {
            draft.signs.removeAll { $0 == sign }
        }
    }

    private func save() {
        do {
            try PlantCheckInStore.save(draft, for: plant, editing: checkIn, in: context)
            // The note field is usually still first responder when Save is tapped.
            // Dismissing mid-editing leaves the sheet presented, so end editing
            // first and dismiss on the next turn of the main actor.
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            Task { @MainActor in dismiss() }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
