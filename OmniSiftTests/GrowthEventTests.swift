import XCTest
@testable import OmniSift

final class GrowthEventTests: XCTestCase {
    func testAllowsOnlyDocumentedNumericCounts() throws {
        XCTAssertNoThrow(
            try GrowthEvent(
                name: .processedCardMilestone,
                appVersion: "1.0.2",
                language: "simplifiedChinese",
                counts: ["processed_card_count": 4]
            )
        )
        XCTAssertThrowsError(
            try GrowthEvent(
                name: .captureSucceeded,
                appVersion: "1.0.2",
                language: "simplifiedChinese",
                counts: ["title": 1]
            )
        )
    }

    func testRejectsNegativeCountsAndOversizedBatches() throws {
        XCTAssertThrowsError(
            try GrowthEvent(
                name: .weeklyReviewGenerated,
                appVersion: "1.0.2",
                language: "english",
                counts: ["review_count": -1]
            )
        )
        let event = try GrowthEvent(
            name: .installFirstLaunch,
            appVersion: "1.0.2",
            language: "english"
        )
        XCTAssertThrowsError(
            try GrowthEventBatch(
                installationID: UUID(),
                events: Array(repeating: event, count: 21)
            )
        )
    }

    func testEncodedEventHasNoContentFields() throws {
        let event = try GrowthEvent(
            name: .paywallViewed,
            appVersion: "1.0.2",
            language: "simplifiedChinese",
            source: .weeklyReview
        )
        let data = try JSONEncoder().encode(event)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(Set(object.keys), ["id", "name", "occurredAt", "appVersion", "language", "source", "counts"])
        XCTAssertNil(object["title"])
        XCTAssertNil(object["url"])
        XCTAssertNil(object["text"])
        XCTAssertNil(object["tags"])
    }

    func testOfflineQueueBatchesAndDeletesOnlyAcknowledgedFiles() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("OmniSiftGrowthEventTests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let events = try (0..<21).map { index in
            try GrowthEvent(
                name: .captureSucceeded,
                occurredAt: Date(timeIntervalSince1970: TimeInterval(index)),
                appVersion: "1.0.2",
                language: "english"
            )
        }
        for event in events {
            try GrowthEventStore.enqueue(event, directoryURL: directory)
        }

        let firstBatch = try GrowthEventStore.pending(directoryURL: directory)
        XCTAssertEqual(firstBatch.count, 20)
        XCTAssertEqual(firstBatch.map(\.event.id), Array(events.prefix(20)).map(\.id))

        try GrowthEventStore.remove(fileNames: firstBatch.map(\.fileName), directoryURL: directory)
        let remaining = try GrowthEventStore.pending(directoryURL: directory)
        XCTAssertEqual(remaining.map(\.event.id), [events.last!.id])
    }
}
