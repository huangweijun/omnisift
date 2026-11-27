import XCTest
@testable import OmniSift

final class WeeklyReviewPolicyTests: XCTestCase {
    private let policy = WeeklyReviewPolicy()

    func testFirstReviewRequiresFourCardsAndIsFree() {
        XCTAssertEqual(
            policy.decision(
                processedCardCount: 3,
                totalReviewCount: 0,
                currentWeekReviewCount: 0,
                latestCurrentWeekCardCount: nil,
                isPremium: false
            ),
            .denied(.notEnoughCards(required: 4))
        )
        XCTAssertEqual(
            policy.decision(
                processedCardCount: 4,
                totalReviewCount: 0,
                currentWeekReviewCount: 0,
                latestCurrentWeekCardCount: nil,
                isPremium: false
            ),
            .allowed(.firstFreeReview)
        )
    }

    func testLaterWeekRequiresPro() {
        XCTAssertEqual(
            policy.decision(
                processedCardCount: 8,
                totalReviewCount: 1,
                currentWeekReviewCount: 0,
                latestCurrentWeekCardCount: nil,
                isPremium: false
            ),
            .denied(.proRequired)
        )
        XCTAssertEqual(
            policy.decision(
                processedCardCount: 8,
                totalReviewCount: 1,
                currentWeekReviewCount: 0,
                latestCurrentWeekCardCount: nil,
                isPremium: true
            ),
            .allowed(.proWeeklyReview)
        )
    }

    func testOneRefreshRequiresFourNewCards() {
        XCTAssertEqual(
            policy.decision(
                processedCardCount: 11,
                totalReviewCount: 2,
                currentWeekReviewCount: 1,
                latestCurrentWeekCardCount: 8,
                isPremium: true
            ),
            .denied(.needsMoreCards(required: 1))
        )
        XCTAssertEqual(
            policy.decision(
                processedCardCount: 12,
                totalReviewCount: 2,
                currentWeekReviewCount: 1,
                latestCurrentWeekCardCount: 8,
                isPremium: true
            ),
            .allowed(.proRefresh)
        )
        XCTAssertEqual(
            policy.decision(
                processedCardCount: 20,
                totalReviewCount: 3,
                currentWeekReviewCount: 2,
                latestCurrentWeekCardCount: 12,
                isPremium: true
            ),
            .denied(.alreadyGenerated)
        )
    }

    func testWeekIntervalChangesAcrossWeekBoundary() {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let policy = WeeklyReviewPolicy(calendar: calendar)
        let sunday = ISO8601DateFormatter().date(from: "2026-07-12T23:59:00Z")!
        let monday = ISO8601DateFormatter().date(from: "2026-07-13T00:01:00Z")!
        XCTAssertNotEqual(
            policy.weekInterval(containing: sunday).start,
            policy.weekInterval(containing: monday).start
        )
    }

    func testGenerationFailureDoesNotConsumeEligibility() {
        let input = (
            processedCardCount: 4,
            totalReviewCount: 0,
            currentWeekReviewCount: 0,
            latestCurrentWeekCardCount: Optional<Int>.none,
            isPremium: false
        )

        let firstAttempt = policy.decision(
            processedCardCount: input.processedCardCount,
            totalReviewCount: input.totalReviewCount,
            currentWeekReviewCount: input.currentWeekReviewCount,
            latestCurrentWeekCardCount: input.latestCurrentWeekCardCount,
            isPremium: input.isPremium
        )
        let retry = policy.decision(
            processedCardCount: input.processedCardCount,
            totalReviewCount: input.totalReviewCount,
            currentWeekReviewCount: input.currentWeekReviewCount,
            latestCurrentWeekCardCount: input.latestCurrentWeekCardCount,
            isPremium: input.isPremium
        )

        XCTAssertEqual(firstAttempt, .allowed(.firstFreeReview))
        XCTAssertEqual(retry, firstAttempt)
    }

    func testRetainsOnlyLatestTwelveDistinctWeeks() {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let base = ISO8601DateFormatter().date(from: "2026-01-05T00:00:00Z")!
        let weeks = (0..<13).compactMap { calendar.date(byAdding: .weekOfYear, value: $0, to: base) }
        let retained = WeeklyReviewPolicy(calendar: calendar).retainedWeekStarts(
            from: weeks + [weeks.last!]
        )

        XCTAssertEqual(retained.count, 12)
        XCTAssertFalse(retained.contains(weeks.first!))
        XCTAssertTrue(retained.contains(weeks.last!))
    }

    func testSavedReviewResultIsReadableWithoutSubscriptionState() {
        let review = WeeklyKnowledgeReview(
            weekStart: Date(timeIntervalSince1970: 0),
            weekEnd: Date(timeIntervalSince1970: 604_800),
            sourceCardCount: 4,
            headline: "A lasting review",
            focusSummary: "Summary",
            emergingJudgments: ["Judgment"],
            knowledgeGaps: ["Gap"],
            explorationDirections: ["Action"],
            recommendedSearches: ["Search"],
            confidence: 0.8,
            languageKey: "english"
        )

        XCTAssertEqual(review.result.headline, "A lasting review")
        XCTAssertEqual(review.result.explorationDirections, ["Action"])
    }
}
