import Foundation

enum GameCategory: String, Codable, CaseIterable, Identifiable {
    case slots
    case wheel
    case crash
    case plinko
    case cards

    var id: String { rawValue }

    var title: String {
        switch self {
        case .slots: "Slots"
        case .wheel: "Wheel"
        case .crash: "Crash"
        case .plinko: "Plinko"
        case .cards: "Cards"
        }
    }

    var symbol: String {
        switch self {
        case .slots: "rectangle.split.3x1"
        case .wheel: "circle.dotted"
        case .crash: "bolt.fill"
        case .plinko: "circle.grid.cross"
        case .cards: "suit.spade.fill"
        }
    }

    var assetName: String { "category_\(rawValue)_icon" }
}

enum Volatility: String, Codable, CaseIterable, Identifiable {
    case low
    case medium
    case high

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

struct CategoryConfiguration: Codable, Hashable {
    var rtp: Double?
    var volatility: Volatility = .medium
    var minimumBet: Double?
    var maximumBet: Double?
    var payoutMechanic = ""
    var segmentCount: Int?
    var bonusTypes: Set<String> = []
    var bonusChance: Double?
    var minimumMultiplier: Double?
    var maximumMultiplier: Double?
    var autoCashout: Double?
    var rowCount: Int?
    var riskLevel: Volatility = .medium
    var cardGameType = "Blackjack"
    var houseEdge: Double?
    var rulesNotes = ""
}

struct SessionDefaults: Codable, Hashable {
    var startingBankroll: Double?
    var takeProfit: Double?
    var stopLoss: Double?
    var durationMinutes: Int?
}

struct GameProfile: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var category: GameCategory
    var gameDescription = ""
    var link = ""
    var coverFilename: String?
    var configuration = CategoryConfiguration()
    var sessionDefaults = SessionDefaults()
    var createdAt = Date()
}

struct SessionEvent: Identifiable, Codable, Hashable {
    var id = UUID()
    var date = Date()
    var kind: String
    var stake: Double
    var payout: Double
    var note = ""

    var change: Double { payout - stake }
}

enum SessionEndReason: String, Codable {
    case manual
    case takeProfit
    case stopLoss
    case timer
}

struct GamingSession: Identifiable, Codable, Hashable {
    var id = UUID()
    var gameID: UUID
    var gameName: String
    var category: GameCategory
    var startedAt = Date()
    var plannedDurationMinutes: Int
    var startingBankroll: Double
    var takeProfit: Double
    var stopLoss: Double
    var events: [SessionEvent] = []
    var endedAt: Date?
    var endReason: SessionEndReason?
    var limitAcknowledged = false
    var note = ""

    var profit: Double { events.reduce(0) { $0 + $1.change } }
    var currentBalance: Double { startingBankroll + profit }
    var roi: Double { startingBankroll > 0 ? profit / startingBankroll * 100 : 0 }
    var isActive: Bool { endedAt == nil }

    var duration: TimeInterval {
        (endedAt ?? Date()).timeIntervalSince(startedAt)
    }

    var triggeredReason: SessionEndReason? {
        if profit >= takeProfit, takeProfit > 0 { return .takeProfit }
        if profit <= -stopLoss, stopLoss > 0 { return .stopLoss }
        if duration >= Double(plannedDurationMinutes * 60) { return .timer }
        return nil
    }

    var compliedWithLimits: Bool {
        guard let endReason else { return true }
        return endReason != .manual || triggeredReason == nil
    }
}

struct PersonalSettings: Codable, Hashable {
    var startingBankroll = 500.0
    var takeProfit = 100.0
    var stopLoss = 50.0
    var sessionDurationMinutes = 60
    var pushNotifications = true
    var limitAlerts = true
    var sessionReminder = true
}

struct AppSnapshot: Codable {
    static let currentVersion = 1

    var version = currentVersion
    var games: [GameProfile]
    var sessions: [GamingSession]
    var activeSession: GamingSession?
    var settings: PersonalSettings
    var coverImages: [String: Data]?
}

enum AppTab: Hashable {
    case library
    case history
    case create
    case insights
    case code
    case profile
}

enum AppError: LocalizedError {
    case invalidImport
    case unsupportedVersion
    case storageFailure

    var errorDescription: String? {
        switch self {
        case .invalidImport: "The selected file is not a valid Slots Universal Session backup."
        case .unsupportedVersion: "This backup was created by an unsupported app version."
        case .storageFailure: "Your changes could not be saved. Please try again."
        }
    }
}
