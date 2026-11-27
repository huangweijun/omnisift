import Foundation

@MainActor
final class GrowthAnalytics {
    static let shared = GrowthAnalytics()

    private let endpoint = URL(string: "https://api.omnisift.cn/api/ios/events")!
    private var isUploading = false

    private init() {}

    func track(
        _ name: GrowthEventName,
        source: GrowthEventSource? = nil,
        counts: [String: Int] = [:],
        onceKey: String? = nil
    ) {
        let defaults = UserDefaults(suiteName: appGroupID)
        if let onceKey, defaults?.bool(forKey: "growth_once_\(onceKey)") == true {
            return
        }
        enqueueGrowthEvent(name, source: source, counts: counts)
        if let onceKey {
            defaults?.set(true, forKey: "growth_once_\(onceKey)")
        }
        Task { await flush() }
    }

    func flush() async {
        guard !isUploading, let secret = SubscriptionService.backendAppSecret else { return }
        guard let pending = try? GrowthEventStore.pending(), !pending.isEmpty else { return }
        isUploading = true
        defer { isUploading = false }

        guard let batch = try? GrowthEventBatch(
            installationID: GrowthEventStore.installationID,
            events: pending.map(\.event)
        ) else { return }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let body = try? encoder.encode(batch) else { return }
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(secret, forHTTPHeaderField: "x-ios-app-secret")
        request.httpBody = body
        request.timeoutInterval = 20

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { return }
            try GrowthEventStore.remove(fileNames: pending.map(\.fileName))
        } catch {
            // Offline and transient failures intentionally retain the queue.
        }
    }
}
