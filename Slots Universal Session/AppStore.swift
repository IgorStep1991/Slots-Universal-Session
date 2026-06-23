import Foundation
import SwiftUI

@MainActor
@Observable
final class AppStore {
    var games: [GameProfile] = []
    var sessions: [GamingSession] = []
    var activeSession: GamingSession?
    var settings = PersonalSettings()
    var selectedTab: AppTab = .library
    var presentedError: String?
    var createRequestID = UUID()
    var isCreatingGame = false

    @ObservationIgnored
    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding = false

    @ObservationIgnored
    private let fileManager = FileManager.default

    init() {
        load()
    }

    func game(withID id: UUID) -> GameProfile? {
        games.first { $0.id == id }
    }

    func beginCreatingGame() {
        createRequestID = UUID()
        selectedTab = .library
        isCreatingGame = true
    }

    func save(game: GameProfile) {
        if let index = games.firstIndex(where: { $0.id == game.id }) {
            games[index] = game
        } else {
            games.append(game)
        }
        persist()
    }

    func delete(game: GameProfile) {
        games.removeAll { $0.id == game.id }
        if activeSession?.gameID == game.id {
            activeSession = nil
        }
        removeCover(filename: game.coverFilename)
        persist()
    }

    func startSession(
        game: GameProfile,
        bankroll: Double,
        takeProfit: Double,
        stopLoss: Double,
        duration: Int
    ) {
        activeSession = GamingSession(
            gameID: game.id,
            gameName: game.name,
            category: game.category,
            plannedDurationMinutes: duration,
            startingBankroll: bankroll,
            takeProfit: takeProfit,
            stopLoss: stopLoss
        )
        persist()
    }

    func addEvent(kind: String, stake: Double, payout: Double, note: String) {
        guard activeSession?.triggeredReason == nil || activeSession?.limitAcknowledged == true else {
            return
        }
        activeSession?.events.append(
            SessionEvent(kind: kind, stake: stake, payout: payout, note: note)
        )
        activeSession?.limitAcknowledged = false
        persist()
    }

    func acknowledgeLimit() {
        activeSession?.limitAcknowledged = true
        persist()
    }

    func finishActiveSession(reason: SessionEndReason? = nil) {
        guard var session = activeSession else { return }
        session.endedAt = Date()
        session.endReason = reason ?? session.triggeredReason ?? .manual
        sessions.insert(session, at: 0)
        activeSession = nil
        selectedTab = .history
        persist()
    }

    func deleteSession(_ session: GamingSession) {
        sessions.removeAll { $0.id == session.id }
        persist()
    }

    func updateSessionNote(id: UUID, note: String) {
        guard let index = sessions.firstIndex(where: { $0.id == id }) else { return }
        sessions[index].note = note
        persist()
    }

    func updateSettings(_ newSettings: PersonalSettings) {
        settings = newSettings
        persist()
    }

    func exportData() throws -> URL {
        let data = try encoder.encode(snapshot)
        let url = fileManager.temporaryDirectory
            .appendingPathComponent("slots-universal-session-backup.json")
        try data.write(to: url, options: .atomic)
        return url
    }

    func importData(from url: URL) throws {
        let didAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didAccess { url.stopAccessingSecurityScopedResource() }
        }
        let data = try Data(contentsOf: url)
        let imported: AppSnapshot
        do {
            imported = try decoder.decode(AppSnapshot.self, from: data)
        } catch {
            throw AppError.invalidImport
        }
        guard imported.version <= AppSnapshot.currentVersion else {
            throw AppError.unsupportedVersion
        }
        games = imported.games
        sessions = imported.sessions
        activeSession = imported.activeSession
        settings = imported.settings
        try restoreCovers(imported.coverImages ?? [:])
        persist()
    }

    func storeCover(data: Data, previousFilename: String?) throws -> String {
        try fileManager.createDirectory(
            at: coversDirectory,
            withIntermediateDirectories: true
        )
        removeCover(filename: previousFilename)
        let filename = "\(UUID().uuidString).jpg"
        try data.write(to: coversDirectory.appendingPathComponent(filename), options: .atomic)
        return filename
    }

    func coverData(filename: String?) -> Data? {
        guard let filename else { return nil }
        return try? Data(contentsOf: coversDirectory.appendingPathComponent(filename))
    }

    private var snapshot: AppSnapshot {
        AppSnapshot(
            games: games,
            sessions: sessions,
            activeSession: activeSession,
            settings: settings,
            coverImages: exportedCovers
        )
    }

    private var exportedCovers: [String: Data] {
        Dictionary(uniqueKeysWithValues: games.compactMap { game in
            guard let filename = game.coverFilename,
                  let data = coverData(filename: filename)
            else {
                return nil
            }
            return (filename, data)
        })
    }

    private var applicationSupportDirectory: URL {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("SlotsUniversalSession", isDirectory: true)
    }

    private var dataURL: URL {
        applicationSupportDirectory.appendingPathComponent("app-data.json")
    }

    private var coversDirectory: URL {
        applicationSupportDirectory.appendingPathComponent("Covers", isDirectory: true)
    }

    private var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }

    private var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    private func load() {
        guard let data = try? Data(contentsOf: dataURL),
              let loaded = try? decoder.decode(AppSnapshot.self, from: data)
        else {
            return
        }
        games = loaded.games
        sessions = loaded.sessions
        activeSession = loaded.activeSession
        settings = loaded.settings
    }

    private func persist() {
        do {
            try fileManager.createDirectory(
                at: applicationSupportDirectory,
                withIntermediateDirectories: true
            )
            try encoder.encode(snapshot).write(to: dataURL, options: .atomic)
        } catch {
            presentedError = AppError.storageFailure.localizedDescription
        }
    }

    private func removeCover(filename: String?) {
        guard let filename else { return }
        try? fileManager.removeItem(at: coversDirectory.appendingPathComponent(filename))
    }

    private func restoreCovers(_ covers: [String: Data]) throws {
        guard !covers.isEmpty else { return }
        try fileManager.createDirectory(at: coversDirectory, withIntermediateDirectories: true)
        for (filename, data) in covers {
            let safeFilename = URL(fileURLWithPath: filename).lastPathComponent
            try data.write(
                to: coversDirectory.appendingPathComponent(safeFilename),
                options: .atomic
            )
        }
    }
}
