import Foundation
import SwiftData

@MainActor
@Observable
final class KnowledgeCompassService {
    var report: CloudAIService.KnowledgeCompassResult?
    var generatedAt: Date?
    var reviews: [WeeklyKnowledgeReview] = []
    var isGenerating = false
    var lastRunError: String?
    var lastDenialReason: WeeklyReviewPolicy.DenialReason?

    private let cloudService = CloudAIService()
    private let policy = WeeklyReviewPolicy()
    private let maxCardsPerReport = 24
    private let reportWindowDays = 30
    private var modelContext: ModelContext?

    func configure(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadReviews()
        importLegacyReviewIfNeeded()
        refreshCurrentReport()
    }

    func generateIfNeeded(cards: [InsightCard], isPremium: Bool) async {
        guard reviews.isEmpty else { return }
        await generateNow(cards: cards, isPremium: isPremium)
    }

    func generateNow(
        cards: [InsightCard],
        isPremium: Bool
    ) async {
        guard !isGenerating else { return }
        let processedCards = eligibleCards(from: cards)
        let currentWeekReviews = reviewsInCurrentWeek()
        let decision = policy.decision(
            processedCardCount: processedCards.count,
            totalReviewCount: reviews.count,
            currentWeekReviewCount: currentWeekReviews.count,
            latestCurrentWeekCardCount: currentWeekReviews.first?.sourceCardCount,
            isPremium: isPremium
        )

        guard case .allowed(let reason) = decision else {
            if case .denied(let denial) = decision {
                lastDenialReason = denial
            }
            lastRunError = nil
            return
        }

        isGenerating = true
        lastRunError = nil
        lastDenialReason = nil
        defer { isGenerating = false }

        do {
            let result = try await cloudService.generateKnowledgeCompass(makeInput(from: processedCards))
            try persist(result, processedCards: processedCards, reason: reason)
            GrowthAnalytics.shared.track(
                reviews.count == 1 ? .firstReviewGenerated : .weeklyReviewGenerated,
                counts: ["source_card_count": processedCards.count]
            )
        } catch {
            lastRunError = error.localizedDescription
        }
    }

    func markCurrentReviewViewed() {
        guard report != nil else { return }
        GrowthAnalytics.shared.track(.firstReviewViewed, onceKey: "first_review_viewed")
    }

    func generationDecision(cards: [InsightCard], isPremium: Bool) -> WeeklyReviewPolicy.Decision {
        let processedCards = eligibleCards(from: cards)
        let currentWeekReviews = reviewsInCurrentWeek()
        return policy.decision(
            processedCardCount: processedCards.count,
            totalReviewCount: reviews.count,
            currentWeekReviewCount: currentWeekReviews.count,
            latestCurrentWeekCardCount: currentWeekReviews.first?.sourceCardCount,
            isPremium: isPremium
        )
    }

    private func eligibleCards(from cards: [InsightCard]) -> [InsightCard] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -reportWindowDays, to: Date()) ?? .distantPast
        return cards
            .filter { $0.status == .processed && $0.createdAt >= cutoff }
            .sorted { $0.createdAt > $1.createdAt }
    }

    private func reviewsInCurrentWeek(now: Date = Date()) -> [WeeklyKnowledgeReview] {
        let interval = policy.weekInterval(containing: now)
        return reviews.filter { interval.contains($0.generatedAt) }
    }

    private func makeInput(from cards: [InsightCard]) -> CloudAIService.KnowledgeCompassInput {
        CloudAIService.KnowledgeCompassInput(
            generatedAt: Date(),
            windowDays: reportWindowDays,
            cards: cards.prefix(maxCardsPerReport).map { card in
                CloudAIService.KnowledgeCompassCard(
                    title: ContentStructure.cleanDisplayText(card.title)
                        ?? ContentStructure.cleanDisplayText(card.sourceTitle)
                        ?? String(card.rawText.prefix(80)),
                    highlight: ContentStructure.cleanDisplayText(card.highlight),
                    summary: ContentStructure.cleanDisplayText(card.summary) ?? card.summary,
                    topics: card.topicNames.cleanedCompassLabels(limit: 5),
                    tags: card.tags.cleanedCompassLabels(limit: 5),
                    entities: card.entityNames.cleanedCompassLabels(limit: 8),
                    sourceTitle: ContentStructure.cleanDisplayText(card.sourceTitle),
                    capturedAt: card.createdAt
                )
            }
        )
    }

    private func persist(
        _ result: CloudAIService.KnowledgeCompassResult,
        processedCards: [InsightCard],
        reason: WeeklyReviewPolicy.GenerationReason
    ) throws {
        guard let modelContext else { return }
        let interval = policy.weekInterval(containing: Date())
        let review = WeeklyKnowledgeReview(
            weekStart: interval.start,
            weekEnd: interval.end,
            sourceCardCount: processedCards.count,
            refreshIndex: reason == .proRefresh ? 1 : 0,
            headline: result.headline,
            focusSummary: result.focusSummary,
            emergingJudgments: result.emergingJudgments,
            knowledgeGaps: result.knowledgeGaps,
            explorationDirections: result.explorationDirections,
            recommendedSearches: result.recommendedSearches,
            confidence: result.confidence,
            languageKey: OutputLanguagePreference.stored.resolvedLanguage.cacheKey
        )
        modelContext.insert(review)
        try modelContext.save()
        loadReviews()
        pruneHistoryIfNeeded()
        refreshCurrentReport()
        clearLegacyCache()
    }

    private func loadReviews() {
        guard let modelContext else { return }
        let descriptor = FetchDescriptor<WeeklyKnowledgeReview>(
            sortBy: [SortDescriptor(\WeeklyKnowledgeReview.generatedAt, order: .reverse)]
        )
        reviews = (try? modelContext.fetch(descriptor)) ?? []
    }

    private func pruneHistoryIfNeeded() {
        guard let modelContext else { return }
        let retained = policy.retainedWeekStarts(from: reviews.map(\.weekStart))
        for review in reviews where !retained.contains(review.weekStart) {
            modelContext.delete(review)
        }
        try? modelContext.save()
        loadReviews()
    }

    private func refreshCurrentReport() {
        guard let current = reviews.first else {
            report = nil
            generatedAt = nil
            return
        }
        report = current.result
        generatedAt = current.generatedAt
    }

    private func importLegacyReviewIfNeeded() {
        guard reviews.isEmpty, let modelContext else { return }
        let defaults = UserDefaults(suiteName: appGroupID)
        guard let data = defaults?.data(forKey: UserDefaultsKeys.cachedKnowledgeCompassReport),
              let cached = try? JSONDecoder().decode(CloudAIService.KnowledgeCompassResult.self, from: data) else {
            return
        }
        let date = defaults?.object(forKey: UserDefaultsKeys.lastKnowledgeCompassAt) as? Date ?? Date()
        let interval = policy.weekInterval(containing: date)
        let review = WeeklyKnowledgeReview(
            weekStart: interval.start,
            weekEnd: interval.end,
            generatedAt: date,
            sourceCardCount: defaults?.integer(forKey: UserDefaultsKeys.lastKnowledgeCompassProcessedCount) ?? 0,
            headline: cached.headline,
            focusSummary: cached.focusSummary,
            emergingJudgments: cached.emergingJudgments,
            knowledgeGaps: cached.knowledgeGaps,
            explorationDirections: cached.explorationDirections,
            recommendedSearches: cached.recommendedSearches,
            confidence: cached.confidence,
            languageKey: defaults?.string(forKey: UserDefaultsKeys.lastKnowledgeCompassLanguage) ?? "unknown"
        )
        modelContext.insert(review)
        try? modelContext.save()
        loadReviews()
        clearLegacyCache()
    }

    private func clearLegacyCache() {
        let defaults = UserDefaults(suiteName: appGroupID)
        defaults?.removeObject(forKey: UserDefaultsKeys.cachedKnowledgeCompassReport)
        defaults?.removeObject(forKey: UserDefaultsKeys.lastKnowledgeCompassAt)
        defaults?.removeObject(forKey: UserDefaultsKeys.lastKnowledgeCompassProcessedCount)
        defaults?.removeObject(forKey: UserDefaultsKeys.lastKnowledgeCompassLanguage)
    }
}

extension WeeklyKnowledgeReview {
    var result: CloudAIService.KnowledgeCompassResult {
        CloudAIService.KnowledgeCompassResult(
            headline: headline,
            focusSummary: focusSummary,
            emergingJudgments: emergingJudgments,
            knowledgeGaps: knowledgeGaps,
            explorationDirections: explorationDirections,
            recommendedSearches: recommendedSearches,
            confidence: confidence
        )
    }
}

private extension Array where Element == String {
    func cleanedCompassLabels(limit: Int) -> [String] {
        var seen = Set<String>()
        return compactMap { label -> String? in
            let cleaned = ContentStructure.cleanKnowledgeLabel(label)
                ?? label.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleaned.isEmpty else { return nil }
            let key = cleaned.normalizedKnowledgeKey
            guard !seen.contains(key) else { return nil }
            seen.insert(key)
            return cleaned
        }
        .prefix(limit)
        .map { $0 }
    }
}
