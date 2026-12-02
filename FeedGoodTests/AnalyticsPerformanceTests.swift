import Foundation
import Testing
@testable import FeedGood

/// PRD-024 Phase 5 (hardening, #138): measured performance for the
/// scheduled-care read models. Each test computes over a garden far larger
/// than any realistic install and pins a generous wall-clock budget, so an
/// accidental quadratic regression fails loudly while ordinary CI variance
/// stays far below the bound. The measured values are printed for the CI log.
struct AnalyticsPerformanceTests {
    private let day: TimeInterval = 86_400

    /// 25 plants x 8 tasks x 52 weekly opportunities = 10_400 opportunities;
    /// every second opportunity is completed with a linked event.
    private func largeGarden() -> (
        tasks: [(plantID: UUID, taskID: UUID)],
        plants: [UUID],
        opportunities: [ScheduledCareOpportunitySnapshot],
        events: [ScheduledCareEventSnapshot]
    ) {
        var tasks: [(UUID, UUID)] = []
        var plants: [UUID] = []
        var opportunities: [ScheduledCareOpportunitySnapshot] = []
        var events: [ScheduledCareEventSnapshot] = []
        for plantIndex in 0..<25 {
            let plantID = UUID()
            plants.append(plantID)
            for taskIndex in 0..<8 {
                let taskID = UUID()
                tasks.append((plantID, taskID))
                for week in 0..<52 {
                    let due = Date(timeIntervalSince1970: Double(week) * 7 * day)
                    if week % 2 == 0 {
                        let eventID = UUID()
                        opportunities.append(ScheduledCareOpportunitySnapshot(
                            id: UUID(),
                            taskID: taskID,
                            plantID: plantID,
                            effectiveDueAt: due,
                            statusRaw: CareOpportunityStatus.completed.rawValue,
                            careEventID: eventID
                        ))
                        events.append(ScheduledCareEventSnapshot(
                            id: eventID,
                            taskID: taskID,
                            plantID: plantID,
                            completedAt: due.addingTimeInterval(3600)
                        ))
                    } else {
                        opportunities.append(ScheduledCareOpportunitySnapshot(
                            id: UUID(),
                            taskID: taskID,
                            plantID: plantID,
                            effectiveDueAt: due,
                            statusRaw: CareOpportunityStatus.open.rawValue,
                            careEventID: nil
                        ))
                    }
                }
            }
        }
        return (tasks, plants, opportunities, events)
    }

    @Test func perTaskStreaksAcrossALargeGardenStayWellWithinBudget() throws {
        let garden = largeGarden()
        let now = Date(timeIntervalSince1970: 53 * 7 * day)
        let start = Date()
        var totals: [Int] = []
        for (_, taskID) in garden.tasks {
            let summary = try CareTaskStreaks.calculate(
                taskID: taskID,
                now: now,
                opportunities: garden.opportunities,
                events: garden.events
            )
            totals.append(summary.longestStreak)
        }
        let elapsed = Date().timeIntervalSince(start)
        print("PERF CareTaskStreaks: \(garden.tasks.count) tasks over \(garden.opportunities.count) opportunities in \(elapsed)s")
        #expect(totals.count == garden.tasks.count)
        #expect(elapsed < 15.0) // TSan lane runs several times slower; budget must stay far above instrumented runs.
    }

    @Test func gardenCareStreakAcrossALargeGardenStaysWellWithinBudget() throws {
        let garden = largeGarden()
        let now = Date(timeIntervalSince1970: 53 * 7 * day)
        let start = Date()
        let summary = try GardenCareStreaks.calculate(
            now: now,
            calendar: Calendar(identifier: .gregorian),
            opportunities: garden.opportunities,
            events: garden.events
        )
        let elapsed = Date().timeIntervalSince(start)
        print("PERF GardenCareStreaks: \(garden.opportunities.count) opportunities in \(elapsed)s")
        _ = summary
        #expect(elapsed < 15.0) // TSan lane runs several times slower; budget must stay far above instrumented runs.
    }

    @Test func plantAnalyticsAcrossALargeGardenStayWellWithinBudget() throws {
        let garden = largeGarden()
        let now = Date(timeIntervalSince1970: 53 * 7 * day)
        let period = DateInterval(start: Date(timeIntervalSince1970: 0), end: now)
        let start = Date()
        var completed = 0
        for plantID in garden.plants {
            let summary = try PlantScheduledCareAnalyticsSummary.calculate(
                plantID: plantID,
                period: period,
                now: now,
                calendar: Calendar(identifier: .gregorian),
                opportunities: garden.opportunities,
                events: garden.events
            )
            completed += 1
            _ = summary
        }
        let elapsed = Date().timeIntervalSince(start)
        print("PERF PlantScheduledCareAnalytics: \(completed) plants over \(garden.opportunities.count) opportunities in \(elapsed)s")
        #expect(completed == garden.plants.count)
        #expect(elapsed < 15.0) // TSan lane runs several times slower; budget must stay far above instrumented runs.
    }
}
