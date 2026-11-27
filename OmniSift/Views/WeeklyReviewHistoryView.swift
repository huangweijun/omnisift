import SwiftUI

struct WeeklyReviewHistoryView: View {
    let reviews: [WeeklyKnowledgeReview]
    @AppStorage(UserDefaultsKeys.outputLanguagePreference, store: UserDefaults(suiteName: appGroupID))
    private var outputLanguageRawValue = OutputLanguagePreference.automatic.rawValue

    private var strings: AppStrings {
        AppStrings(rawPreferenceValue: outputLanguageRawValue)
    }

    var body: some View {
        List(reviews) { review in
            NavigationLink {
                WeeklyReviewDetailView(review: review, strings: strings)
            } label: {
                VStack(alignment: .leading, spacing: 7) {
                    Text(review.headline)
                        .font(.headline)
                        .lineLimit(2)
                    Text(strings.reviewWeek(review.weekStart, review.weekEnd))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Label(strings.reviewSourceCards(review.sourceCardCount), systemImage: "rectangle.stack")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                .padding(.vertical, 4)
            }
        }
        .navigationTitle(strings.weeklyReviewHistory)
    }
}

private struct WeeklyReviewDetailView: View {
    let review: WeeklyKnowledgeReview
    let strings: AppStrings

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(review.headline)
                        .font(.title2.weight(.bold))
                    Text(review.focusSummary)
                        .font(.body)
                        .foregroundStyle(.secondary)
                    Text(strings.reviewWeek(review.weekStart, review.weekEnd))
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                ReviewSection(title: strings.emergingJudgments, icon: "sparkles", items: review.emergingJudgments)
                ReviewSection(title: strings.knowledgeGaps, icon: "circle.dashed", items: review.knowledgeGaps)
                ReviewSection(title: strings.explorationDirections, icon: "arrow.triangle.branch", items: review.explorationDirections)
                ReviewSection(title: strings.recommendedSearches, icon: "magnifyingglass", items: review.recommendedSearches)
            }
            .padding(20)
        }
        .navigationTitle(strings.weeklyReview)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ReviewSection: View {
    let title: String
    let icon: String
    let items: [String]

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Label(title, systemImage: icon)
                    .font(.headline)
                ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(index + 1)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(Color.accentColor, in: Circle())
                        Text(item)
                            .font(.subheadline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding(16)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}
