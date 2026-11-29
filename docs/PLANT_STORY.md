# Plant story implementation notes

The combined timeline is a read-only projection of the existing CareEvent, JournalEntry, Quiet Period snapshot and PlantCheckIn records. No record is copied into a new history store. Records are filtered by plant ID, sorted newest first, with namespaced stable IDs breaking equal-date ties. The UI distinguishes recorded care, journal observations, plant changes, Quiet Period history and explicitly labelled plant check-in observations.

Journal source editing is offered through the existing JournalEditor; deletion remains in the confirmed Journal screen. Care history stays read-only in the current product. The projection still reflects underlying care-source changes in tests, without adding an unapproved care-history editing flow. Deleting a care task preserves its events as before.

Milestone schema/archive compatibility is delivered first in PR #25. Timeline integration should use that merged baseline. The PlantDetailView growing-context changes belong to another slice; do not overwrite them while adding a route. All screenshots and tests use synthetic plant names and notes, never owner journal content.

Plant check-ins are captured separately from the free-form Journal and care completion flows. The editor stores the observation date, selected observable signs, optional note and optional locally prepared photo through PlantCheckInStore. Check-ins appear as a distinct “Plant check-in · observation” story item, with edit/delete actions. Archived plants retain their story but do not expose a new-check-in action. Unknown future sign IDs display as “Other observation”; editing is withheld for those records so an edit cannot silently discard unrecognised data.

Verification cases: mixed-source order, deterministic ties and namespaced IDs, plant isolation, empty/single-source stories, milestone visibility, check-in capture/edit/delete, archived-plant behavior, source edits/deletions and no unrelated record loss. CI plus actual screenshot pixel inspection are separate from physical-device and installed-store migration acceptance.
