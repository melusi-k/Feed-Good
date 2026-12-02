import SwiftUI
import SwiftData

struct PlantStoryView: View {
    let plant: Plant
    @Query private var careEvents: [CareEvent]
    @Query private var journalEntries: [JournalEntry]
    @Query private var quietPeriodSnapshots: [QuietPeriodTaskSnapshot]
    @Query private var plantCheckIns: [PlantCheckIn]
    @Environment(\.modelContext) private var modelContext
    @State private var adding = false
    @State private var addingCheckIn = false
    @State private var editingCheckIn: PlantCheckIn?
    @State private var deletingCheckIn: PlantCheckIn?
    @State private var checkInError: String?
    @State private var editing: JournalEntry?

    private var items: [PlantStoryItem] {
        PlantStory.items(
            plantID: plant.id,
            careEvents: careEvents,
            journalEntries: journalEntries,
            quietPeriodSnapshots: quietPeriodSnapshots,
            plantCheckIns: plantCheckIns
        )
    }

    var body: some View {
        List {
            Section {
                if let archivedAt = plant.archivedAt {
                    Label("Archived \(archivedAt.formatted(date: .abbreviated, time: .omitted)) · Not in active care", systemImage: "archivebox")
                        .font(.callout.weight(.medium))
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("story.archivedStatus")
                }
                Text("Care you've recorded and moments you've noticed, newest first. These are your records, not a plant-health assessment.")
                    .font(.callout).foregroundStyle(.secondary)
                NavigationLink("Open plant journal") { JournalView(plant: plant) }
                    .accessibilityIdentifier("story.journal")
                NavigationLink("Open growth review") { GrowthReviewView(plant: plant) }
                    .accessibilityIdentifier("story.growth")
            }
            Section { PlantJournalPromptCard(plant: plant) }
            if items.isEmpty {
                ContentUnavailableView("A story waiting to grow", systemImage: "leaf", description: Text("Record care in this plant's routine, or add an observation, photo or milestone."))
                    .accessibilityIdentifier("story.empty")
            }
            ForEach(items) { item in
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Label(kindLabel(item), systemImage: kindIcon(item))
                            .font(.headline).foregroundStyle(FeedGoodTheme.leaf)
                        Spacer()
                        Text(item.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    switch item {
                    case .care(let event):
                        Text(event.taskTitle).font(.subheadline.weight(.medium))
                        if !event.note.isEmpty { Text(event.note).fixedSize(horizontal: false, vertical: true) }
                        if plant.archivedAt == nil {
                            NavigationLink("Open care routine and history") { PlantCareView(plant: plant) }
                                .font(.callout)
                        }
                    case .journal(let entry):
                        if let photo = entry.photoData {
                            PlantPhotoView(photoData: photo).frame(height: 190).clipped().accessibilityLabel("Journal photo")
                        }
                        if !entry.note.isEmpty { Text(entry.note).fixedSize(horizontal: false, vertical: true) }
                        Button("Edit observation") { editing = entry }
                            .font(.callout).accessibilityIdentifier("story.edit.\(entry.id)")
                    case .quietPeriod(let snapshot):
                        Text(snapshot.taskTitleSnapshot).font(.subheadline.weight(.medium))
                        Text(quietPeriodDescription(snapshot))
                            .font(.callout).foregroundStyle(.secondary)
                    case .checkIn(let checkIn):
                        Text(checkIn.displaySignLabels.joined(separator: " · "))
                            .font(.subheadline.weight(.medium))
                            .accessibilityIdentifier("story.checkIn.signs.\(checkIn.id)")
                        if let photo = checkIn.photoData {
                            PlantPhotoView(photoData: photo)
                                .frame(height: 190)
                                .clipped()
                                .accessibilityLabel("Plant check-in photo")
                        }
                        if !checkIn.note.isEmpty {
                            Text(checkIn.note).fixedSize(horizontal: false, vertical: true)
                        }
                        if checkIn.unknownSignRawValues.isEmpty {
                            Button("Edit check-in") { editingCheckIn = checkIn }
                                .font(.callout)
                                .accessibilityIdentifier("story.checkIn.edit.\(checkIn.id)")
                        }
                        Button("Delete check-in", role: .destructive) { deletingCheckIn = checkIn }
                            .font(.callout)
                            .accessibilityIdentifier("story.checkIn.delete.\(checkIn.id)")
                    }
                }
                .padding(.vertical, 6)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("story.row.\(item.id)")
            }
        }
        .feedGoodCollectionMotion(value: items.map(\.id))
        .scrollContentBackground(.hidden)
        .background(FeedGoodTheme.background)
        .feedGoodHeader("Plant story")
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button("Add observation", systemImage: "plus") { adding = true }
                    .accessibilityIdentifier("story.add")
                if plant.archivedAt == nil {
                    Button("Add check-in", systemImage: "leaf") { addingCheckIn = true }
                        .accessibilityIdentifier("story.addCheckIn")
                }
            }
        }
        .sheet(isPresented: $adding) { JournalEditor(plants: [plant]) }
        .sheet(item: $editing) { JournalEditor(plants: [plant], entry: $0) }
        .sheet(isPresented: $addingCheckIn) { PlantCheckInEditor(plant: plant) }
        .sheet(item: $editingCheckIn) { PlantCheckInEditor(plant: plant, checkIn: $0) }
        // iOS 26 presents this confirmationDialog's destructive action as a
        // clipped element at the bottom edge of the screen that XCTest computes
        // a {-1, -1} hit point for (and can re-parent the triggering row into
        // the dialog under its identifier). A small sheet keeps exactly one
        // accessible, hittable Delete button; swiping it away keeps the
        // check-in, matching the dialog's implicit cancel.
        .sheet(item: $deletingCheckIn) { checkIn in
            ScrollView {
                VStack(spacing: 16) {
                    Text("Delete this plant check-in?")
                        .font(.headline)
                    Text("This can't be undone.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button(role: .destructive) {
                        do {
                            try PlantCheckInStore.delete(checkIn, in: modelContext)
                            deletingCheckIn = nil
                        } catch {
                            deletingCheckIn = nil
                            checkInError = "Couldn't delete this check-in. It has been kept. Try again."
                        }
                    } label: {
                        Text("Delete check-in")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .accessibilityIdentifier("Delete check-in")
                }
                .padding()
            }
            .presentationDetents([.height(240)])
            .presentationDragIndicator(.visible)
        }
        .alert("Plant check-in", isPresented: Binding(get: { checkInError != nil }, set: { if !$0 { checkInError = nil } })) {
            Button("OK") { checkInError = nil }
        } message: {
            Text(checkInError ?? "")
        }
    }

    private func kindLabel(_ item: PlantStoryItem) -> String {
        switch item {
        case .care: return "Recorded care"
        // A plant change is labelled explicitly so it reads as a record of what the
        // person changed, never as care completed or a plant-health assessment.
        case .journal(let entry):
            if let change = entry.changeKind { return "Plant change: \(change.title)" }
            return entry.milestone?.title ?? "Journal observation"
        case .checkIn: return "Plant check-in · observation"
        case .quietPeriod(let snapshot):
            switch snapshot.membershipStatusRaw {
            case QuietPeriodMembershipStatus.removed.rawValue: return "Quiet Period · removed task"
            case QuietPeriodMembershipStatus.disabled.rawValue: return "Quiet Period · disabled task"
            default:
                switch snapshot.quietPeriod?.statusRaw ?? QuietPeriodStatus.ended.rawValue {
                case QuietPeriodStatus.scheduled.rawValue: return "Quiet Period · scheduled task"
                case QuietPeriodStatus.active.rawValue: return "Quiet Period · paused task"
                case QuietPeriodStatus.cancelled.rawValue: return "Quiet Period · cancelled"
                default: return "Quiet Period · ended"
                }
            }
        }
    }

    private func kindIcon(_ item: PlantStoryItem) -> String {
        switch item {
        case .care: return "drop"
        case .journal(let entry):
            if entry.changeKind != nil { return "arrow.triangle.2.circlepath" }
            return entry.milestone == nil ? "book.closed" : "sparkle"
        case .quietPeriod: return "pause.circle"
        case .checkIn: return "leaf"
        }
    }

    private func quietPeriodDescription(_ snapshot: QuietPeriodTaskSnapshot) -> String {
        switch snapshot.membershipStatusRaw {
        case QuietPeriodMembershipStatus.removed.rawValue: return "This task was removed from the care routine. Its Quiet Period history is retained."
        case QuietPeriodMembershipStatus.disabled.rawValue: return "This task was disabled and is no longer part of the Quiet Period."
        default: return "This task was included in a Quiet Period."
        }
    }
}
