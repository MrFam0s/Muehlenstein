// SPDX-License-Identifier: AGPL-3.0-or-later
import Foundation
import Observation

@MainActor @Observable final class GameStore {
    private(set) var game: SavedGame?
    private(set) var position: Position?
    private(set) var network: LocalMatchSession?
    private(set) var boardID = UUID()
    enum Activity { case computer, hint }
    private(set) var activity: Activity?
    var isThinking: Bool { activity != nil }
    var selectedNode: Int?
    var hint: EngineAction? { didSet { if hint != oldValue { hintExplanation = nil } } }
    private(set) var hintExplanation: HintExplanation?
    let searchProgress = DelayedSearchProgress()
    var errorMessage: String?
    private var generation = UUID()
    private var worker: Task<Void, Never>?
    private let saveURL: URL
    private let usesDisk: Bool
    private var unreadableSave = false
    private let pacing: ComputerPacing
    private var activeSearch: SearchCancellation?

    init(inMemory: Bool = false, storageURL: URL? = nil, pacing: ComputerPacing = .natural) {
        self.pacing = pacing
        usesDisk = !inMemory
        saveURL = storageURL ?? URL.applicationSupportDirectory.appending(path: "Muehlenstein/current-game.json")
        guard !inMemory, FileManager.default.fileExists(atPath: saveURL.path) else { return }
        do {
            let saved = try JSONDecoder().decode(SavedGame.self, from: Data(contentsOf: saveURL))
            guard saved.schema == 2, saved.engineRevision == "8901a06f088bf49a1602fee8686ed25ac5a33925" else {
                throw EngineError.rejected("saveVersion")
            }
            // The Rust replay validates the whole transcript before accepting it.
            position = try Engine.query(saved)
            game = saved
            if saved.settings.opponent == .network {
                network = try LocalMatchSession(restoring: saved)
                observeNetwork()
            }
        } catch {
            unreadableSave = true
            game = nil; position = nil; network = nil
            errorMessage = L10n.text("restore_error")
        }
    }
    var isHumanTurn: Bool {
        guard let game, let position, !position.isOver else { return false }
        if game.settings.opponent == .network { return network?.canPlay == true }
        return game.settings.opponent == .local || position.side == 0
    }
    var canUndo: Bool { game?.settings.opponent != .network && !(game?.moves.isEmpty ?? true) && !isThinking }
    var canHint: Bool { game?.settings.opponent != .network && isHumanTurn }
    var hasOngoingGame: Bool { position?.isOver == false }
    var hasUnacknowledgedResult: Bool {
        guard let game, let position, position.isOver else { return false }
        return game.dismissedResult != position.fen
    }
    func acknowledgeResult() {
        guard let position, position.isOver else { return }
        game?.dismissedResult = position.fen
        persist()
    }

    private var progressForNextGame: AdaptiveStrength {
        guard let game, let position else { return AdaptiveStrength() }
        return game.strengthAfterGame(at: position)
    }
    var recommendedLevel: Int { progressForNextGame.level }

    @discardableResult func start(_ settings: GameSettings) -> Bool {
        guard settings.opponent != .network, protectUnreadableSave() else { return false }
        do {
            let progress = progressForNextGame
            var next = SavedGame(settings: settings, history: GameHistory(), priorStrength: progress)
            next.settings.adaptive = settings.opponent == .computer && settings.adaptive
            if next.settings.adaptive { next.settings.level = progress.level }
            let position = try Engine.query(next)
            // Keep the previous board, peer and pending turn until the replacement is durable.
            do { try write(next) }
            catch {
                errorMessage = L10n.text("start_save_error")
                return false
            }
            network?.stop()
            network = nil
            cancelWork()
            boardID = UUID()
            game = next
            self.position = position
            selectedNode = nil
            hint = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
    @discardableResult func adoptNetwork(_ session: LocalMatchSession) -> Bool {
        guard session.hasStarted, var game = session.game, let position = session.position,
              protectUnreadableSave() else { return false }
        game.priorStrength = progressForNextGame
        do {
            if session.isHost, session.phase != .connected, var previous = self.game {
                previous.previousGameData = nil
                game.previousGameData = try JSONEncoder().encode(previous)
            }
            try write(game)
        } catch {
            errorMessage = L10n.text("save_error")
            return false
        }
        cancelWork()
        network?.stop()
        network = session
        self.game = game
        self.position = position
        boardID = UUID()
        selectedNode = nil
        hint = nil
        observeNetwork()
        return true
    }
    func restorePreviousGame() {
        guard let data = game?.previousGameData, network?.isConnected == false else { return }
        do {
            let previous = try JSONDecoder().decode(SavedGame.self, from: data)
            let restored = try Engine.query(previous)
            let session = previous.settings.opponent == .network ? try LocalMatchSession(restoring: previous) : nil
            try write(previous)
            network?.stop()
            game = previous
            position = restored
            network = session
            boardID = UUID()
            selectedNode = nil
            hint = nil
            observeNetwork()
            session?.reconnect()
            resumeComputer()
        } catch { errorMessage = L10n.text("restore_error") }
    }
    private func observeNetwork() {
        network?.onUpdate = { [weak self] game, position in
            guard let self, self.game?.network?.id == game.network?.id else { return false }
            var next = game
            next.priorStrength = self.game?.priorStrength
            next.previousGameData = nil
            if self.position?.fen == position.fen {
                next.dismissedResult = self.game?.dismissedResult
            }
            next.updatedAt = Date()
            do { try self.write(next) }
            catch {
                self.errorMessage = L10n.text("network_save_error")
                return false
            }
            self.game = next
            self.position = position
            self.selectedNode = nil
            self.hint = nil
            return true
        }
    }
    func tap(_ node: Int) {
        guard let position, isHumanTurn, !isThinking else { return }
        hint = nil
        if let selectedNode, let action = position.legal.first(where: { $0.kind == 1 && $0.from == selectedNode && $0.to == node }) {
            apply(action)
        } else if selectedNode == nil, let action = position.legal.first(where: { ($0.kind == 0 || $0.kind == 2) && $0.to == node }) {
            apply(action)
        } else if position.legal.contains(where: { $0.kind == 1 && $0.from == node }) {
            selectedNode = selectedNode == node ? nil : node
        } else { selectedNode = nil }
    }
    // A list entry already specifies the complete action; it must not toggle board selection.
    func play(_ action: EngineAction) {
        guard isHumanTurn, !isThinking else { return }
        apply(action)
    }
    private func apply(_ action: EngineAction) {
        if let network {
            selectedNode = nil
            hint = nil
            network.play(action)
            return
        }
        guard var next = game, let position, position.legal.contains(action) else { return }
        if next.settings.opponent == .computer, position.side == 1 {
            if let previous = next.playedComputerLevel, previous != next.settings.level {
                next.playedAtMultipleLevels = true
            }
            next.playedComputerLevel = next.settings.level
        }
        next.record(GameHistoryEntry(kind: .move, moveNumber: next.moves.count + 1, side: position.side, notation: action.notation))
        next.moves.append(MoveRecord(notation: action.notation, side: position.side))
        do {
            let updated = try Engine.query(next)
            game = next
            self.position = updated
            selectedNode = nil
            hint = nil
            persist()
            resumeComputer()
        } catch { errorMessage = error.localizedDescription }
    }
    func undo() {
        guard canUndo, var next = game else { return }
        cancelWork()
        let previousCount = next.moves.count
        // Initialize the journal before removing moves, including legacy saves.
        let previousEntries = next.historyEntries
        if next.history == nil { next.history = GameHistory(includesWholeGame: false, entries: previousEntries) }
        if next.settings.opponent == .computer {
            while next.moves.last?.side == 1 { next.moves.removeLast() }
            while next.moves.last?.side == 0 { next.moves.removeLast() }
        } else { next.moves.removeLast() }
        do {
            let updated = try Engine.query(next)
            next.record(GameHistoryEntry(kind: .undo, moveNumber: previousCount, side: position?.side ?? 0, remainingMoves: next.moves.count))
            next.dismissedResult = nil
            game = next
            position = updated
            selectedNode = nil
            hint = nil
            persist()
        } catch { errorMessage = error.localizedDescription }
    }
    func resumeComputer() {
        guard !isThinking, let game, let position, !position.isOver,
              game.settings.opponent == .computer, position.side == 1 else { return }
        search(isHint: false)
    }
    func updateComputerSettings(_ settings: GameSettings) {
        guard var next = game, next.settings.opponent == .computer, position?.isOver == false else { return }
        let level = settings.adaptive ? recommendedLevel : settings.level
        // A pre-1.6.1 save has no explicit played level. Preserve it before editing.
        if next.playedComputerLevel == nil && next.moves.contains(where: { $0.side == 1 }) {
            next.playedComputerLevel = next.settings.level
        }
        next.settings.adaptive = settings.adaptive
        next.settings.level = level
        next.settings.algorithm = settings.algorithm
        next.settings.effort = settings.effort
        next.settings.style = settings.style
        next.settings.openingBook = settings.openingBook
        guard next.settings != game?.settings else { return }
        do {
            let updated = try Engine.query(next)
            cancelWork()
            game = next
            position = updated
            hint = nil
            persist()
            resumeComputer()
        } catch { errorMessage = error.localizedDescription }
    }
    func toggleHint() {
        guard canHint else { return }
        if hint != nil || activity == .hint {
            cancelWork()
            hint = nil
            selectedNode = nil
            return
        }
        guard !isThinking else { return }
        search(isHint: true)
    }
    private func search(isHint: Bool) {
        guard let game else { return }
        let cancellation: SearchCancellation
        do { cancellation = try SearchCancellation() }
        catch { errorMessage = error.localizedDescription; return }
        activeSearch = cancellation
        searchProgress.start()
        activity = isHint ? .hint : .computer
        let clock = ContinuousClock()
        let visibleAfter = clock.now.advanced(by: isHint ? .zero : pacing.minimumTime(action: position?.action ?? 0, phase: position?.phase ?? 1))
        let token = generation
        worker = Task { [weak self] in
            do {
                // Rust receives a value snapshot and never touches UI-owned state.
                let result = try await withTaskCancellationHandler {
                    try await Task.detached(priority: .userInitiated) {
                        try Engine.query(game, search: true, isHint: isHint, cancellation: cancellation)
                    }.value
                } onCancel: { cancellation.cancel() }
                guard let self, self.generation == token else { return }
                self.searchProgress.finish()
                // A monotonic, cancellable deadline: slow searches add no extra pause.
                try await clock.sleep(until: visibleAfter)
                try Task.checkCancellation()
                guard self.generation == token else { return }
                self.activity = nil
                self.activeSearch = nil
                guard let best = result.best else { throw EngineError.rejected("noBestMove") }
                if isHint {
                    self.hint = best
                    self.hintExplanation = HintExplanation(action: best, source: result.moveSource, facts: result.moveInsights ?? [])
                    self.selectedNode = best.kind == 1 ? best.from : nil
                    self.game?.record(GameHistoryEntry(kind: .hint, moveNumber: game.moves.count, side: result.side, notation: best.notation))
                    self.persist()
                } else { self.apply(best) }
            } catch is CancellationError {
                guard let self, self.generation == token else { return }
                self.searchProgress.finish()
                self.activity = nil
                self.activeSearch = nil
            } catch {
                guard let self, self.generation == token else { return }
                self.searchProgress.finish()
                self.activity = nil
                self.activeSearch = nil
                self.errorMessage = error.localizedDescription
            }
        }
    }
    func suspend() { cancelWork() }
    private func cancelWork() {
        searchProgress.finish()
        generation = UUID()
        activeSearch?.cancel()
        activeSearch = nil
        worker?.cancel()
        worker = nil
        activity = nil
    }
    private func protectUnreadableSave() -> Bool {
        guard unreadableSave else { return true }
        do {
            let backup = saveURL.deletingPathExtension().appendingPathExtension("recovery-\(UUID().uuidString).json")
            try FileManager.default.copyItem(at: saveURL, to: backup)
            unreadableSave = false
            return true
        } catch {
            errorMessage = L10n.text("backup_failed")
            return false
        }
    }
    private func write(_ game: SavedGame) throws {
        guard usesDisk else { return }
        try FileManager.default.createDirectory(at: saveURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(game).write(to: saveURL, options: .atomic)
    }
    private func persist() {
        guard usesDisk, var game else { return }
        game.updatedAt = Date()
        self.game = game
        do { try write(game) } catch { errorMessage = L10n.text("save_error") }
    }
    // Deterministic UI-test fixture; never loaded during ordinary launches.
    func loadPreviewGame(notations: [String] = ["a7", "d7", "g7", "b6", "d6", "f6", "c5", "d5"]) {
        cancelWork()
        var demo = SavedGame(settings: GameSettings(opponent: .local), history: GameHistory())
        do {
            var updated = try Engine.query(demo)
            for notation in notations {
                demo.record(GameHistoryEntry(kind: .move, moveNumber: demo.moves.count + 1, side: updated.side, notation: notation))
                demo.moves.append(MoveRecord(notation: notation, side: updated.side))
                updated = try Engine.query(demo)
            }
            position = updated
            game = demo
        } catch { errorMessage = error.localizedDescription }
    }
}
