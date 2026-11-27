import Foundation

struct WeeklyReviewPolicy {
    enum GenerationReason: Equatable {
        case firstFreeReview
        case proWeeklyReview
        case proRefresh
    }

    enum DenialReason: Equatable {
        case notEnoughCards(required: Int)
        case proRequired
        case alreadyGenerated
        case needsMoreCards(required: Int)
    }

    enum Decision: Equatable {
        case allowed(GenerationReason)
        case denied(DenialReason)
    }

    static let minimumCards = 4
    static let refreshCardThreshold = 4
    static let retainedWeeks = 12

    var calendar: Calendar = .current

    func decision(
        processedCardCount: Int,
        totalReviewCount: Int,
        currentWeekReviewCount: Int,
        latestCurrentWeekCardCount: Int?,
        isPremium: Bool
    ) -> Decision {
        guard processedCardCount >= Self.minimumCards else {
            return .denied(.notEnoughCards(required: Self.minimumCards))
        }
        if totalReviewCount == 0 {
            return .allowed(.firstFreeReview)
        }
        guard isPremium else {
            return .denied(.proRequired)
        }
        guard currentWeekReviewCount > 0 else {
            return .allowed(.proWeeklyReview)
        }
        guard currentWeekReviewCount == 1 else {
            return .denied(.alreadyGenerated)
        }

        let cardDelta = processedCardCount - (latestCurrentWeekCardCount ?? processedCardCount)
        guard cardDelta >= Self.refreshCardThreshold else {
            return .denied(.needsMoreCards(required: Self.refreshCardThreshold - max(cardDelta, 0)))
        }
        return .allowed(.proRefresh)
    }

    func weekInterval(containing date: Date) -> DateInterval {
        if let interval = calendar.dateInterval(of: .weekOfYear, for: date) {
            return interval
        }
        let start = calendar.startOfDay(for: date)
        return DateInterval(start: start, duration: 7 * 24 * 60 * 60)
    }

    func retainedWeekStarts(from weekStarts: [Date]) -> Set<Date> {
        Set(Set(weekStarts).sorted(by: >).prefix(Self.retainedWeeks))
    }
}
