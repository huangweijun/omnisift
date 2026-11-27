import Foundation

enum GrowthEventName: String, Codable, CaseIterable {
    case installFirstLaunch = "install_first_launch"
    case captureStarted = "capture_started"
    case captureSucceeded = "capture_succeeded"
    case firstCardProcessed = "first_card_processed"
    case processedCardMilestone = "processed_card_milestone"
    case firstReviewGenerated = "first_review_generated"
    case weeklyReviewGenerated = "weekly_review_generated"
    case firstReviewViewed = "first_review_viewed"
    case paywallViewed = "paywall_viewed"
    case trialStarted = "trial_started"
    case purchaseSucceeded = "purchase_succeeded"
    case purchaseRestored = "purchase_restored"
}

enum GrowthEventSource: String, Codable, CaseIterable {
    case appLaunch = "app_launch"
    case shareExtension = "share_extension"
    case clipboard = "clipboard"
    case pendingShareImport = "pending_share_import"
    case dailyLimit = "daily_limit"
    case settings = "settings"
    case starMapOrganization = "star_map_organization"
    case weeklyReview = "weekly_review"
    case purchaseFlow = "purchase_flow"
}

enum GrowthEventValidationError: LocalizedError {
    case unsupportedCount(String)
    case invalidCount(String)

    var errorDescription: String? {
        switch self {
        case .unsupportedCount(let key): "Unsupported analytics count: \(key)"
        case .invalidCount(let key): "Analytics count must be non-negative: \(key)"
        }
    }
}

struct GrowthEvent: Codable, Identifiable, Equatable {
    static let allowedCountKeys: Set<String> = [
        "processed_card_count",
        "source_card_count",
        "review_count"
    ]

    let id: UUID
    let name: GrowthEventName
    let occurredAt: Date
    let appVersion: String
    let language: String
    let source: GrowthEventSource?
    let counts: [String: Int]

    init(
        id: UUID = UUID(),
        name: GrowthEventName,
        occurredAt: Date = Date(),
        appVersion: String,
        language: String,
        source: GrowthEventSource? = nil,
        counts: [String: Int] = [:]
    ) throws {
        for (key, value) in counts {
            guard Self.allowedCountKeys.contains(key) else {
                throw GrowthEventValidationError.unsupportedCount(key)
            }
            guard value >= 0 else {
                throw GrowthEventValidationError.invalidCount(key)
            }
        }
        self.id = id
        self.name = name
        self.occurredAt = occurredAt
        self.appVersion = appVersion
        self.language = language
        self.source = source
        self.counts = counts
    }
}

struct GrowthEventBatch: Codable {
    static let maximumEventCount = 20

    let installationID: UUID
    let events: [GrowthEvent]

    init(installationID: UUID, events: [GrowthEvent]) throws {
        guard !events.isEmpty, events.count <= Self.maximumEventCount else {
            throw GrowthEventBatchError.invalidEventCount
        }
        self.installationID = installationID
        self.events = events
    }
}

enum GrowthEventBatchError: Error {
    case invalidEventCount
}

struct PendingGrowthEventFile {
    let fileName: String
    let event: GrowthEvent
}

enum GrowthEventStore {
    static func enqueue(_ event: GrowthEvent) throws {
        try enqueue(event, directoryURL: appGroupDirectoryURL)
    }

    static func enqueue(_ event: GrowthEvent, directoryURL: URL?) throws {
        guard let directoryURL else { throw GrowthEventStoreError.appGroupUnavailable }
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        let fileName = "\(event.id.uuidString).json"
        let data = try encoder.encode(event)
        try data.write(to: directoryURL.appendingPathComponent(fileName), options: .atomic)
    }

    static func pending(limit: Int = GrowthEventBatch.maximumEventCount) throws -> [PendingGrowthEventFile] {
        try pending(limit: limit, directoryURL: appGroupDirectoryURL)
    }

    static func pending(
        limit: Int = GrowthEventBatch.maximumEventCount,
        directoryURL: URL?
    ) throws -> [PendingGrowthEventFile] {
        guard let directoryURL else { throw GrowthEventStoreError.appGroupUnavailable }
        guard FileManager.default.fileExists(atPath: directoryURL.path) else { return [] }
        return try FileManager.default.contentsOfDirectory(at: directoryURL, includingPropertiesForKeys: nil)
            .filter { isValidFileName($0.lastPathComponent) }
            .compactMap { url in
                guard let data = try? Data(contentsOf: url),
                      let event = try? decoder.decode(GrowthEvent.self, from: data) else { return nil }
                return PendingGrowthEventFile(fileName: url.lastPathComponent, event: event)
            }
            .sorted { $0.event.occurredAt < $1.event.occurredAt }
            .prefix(max(0, min(limit, GrowthEventBatch.maximumEventCount)))
            .map { $0 }
    }

    static func remove(fileNames: [String]) throws {
        try remove(fileNames: fileNames, directoryURL: appGroupDirectoryURL)
    }

    static func remove(fileNames: [String], directoryURL: URL?) throws {
        guard let directoryURL else { throw GrowthEventStoreError.appGroupUnavailable }
        for fileName in fileNames where isValidFileName(fileName) {
            let url = directoryURL.appendingPathComponent(fileName)
            if FileManager.default.fileExists(atPath: url.path) {
                try FileManager.default.removeItem(at: url)
            }
        }
    }

    static var installationID: UUID {
        let defaults = UserDefaults(suiteName: appGroupID)
        if let raw = defaults?.string(forKey: "growth_installation_id"), let id = UUID(uuidString: raw) {
            return id
        }
        let id = UUID()
        defaults?.set(id.uuidString, forKey: "growth_installation_id")
        return id
    }

    private static var appGroupDirectoryURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupID)?
            .appendingPathComponent("GrowthEvents", isDirectory: true)
    }

    private static func isValidFileName(_ fileName: String) -> Bool {
        let pattern = #"^[0-9A-Fa-f-]{36}\.json$"#
        return fileName == (fileName as NSString).lastPathComponent
            && fileName.range(of: pattern, options: .regularExpression) != nil
    }

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}

enum GrowthEventStoreError: Error {
    case appGroupUnavailable
}

func enqueueGrowthEvent(
    _ name: GrowthEventName,
    source: GrowthEventSource? = nil,
    counts: [String: Int] = [:]
) {
    let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "unknown"
    let language = OutputLanguagePreference.stored.resolvedLanguage.cacheKey
    guard let event = try? GrowthEvent(
        name: name,
        appVersion: version,
        language: language,
        source: source,
        counts: counts
    ) else { return }
    try? GrowthEventStore.enqueue(event)
}
