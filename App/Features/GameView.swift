// SPDX-License-Identifier: AGPL-3.0-or-later
import SwiftUI

struct GameView: View {
    @Environment(\.accentPalette) private var palette
    @Environment(\.usesCompactSideToolbar) private var usesCompactSideToolbar
    @Bindable var store: GameStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicType
    @Environment(AppPreferences.self) private var preferences
    @State private var showingNetwork = false
    @State private var showingHistory = false
    @State private var showingRules = false
    @State private var showingNewGame = false
    @State private var showingMoves = false
    @State private var showingHintExplanation = false
    @State private var showingDisplayOptions = false
    @State private var showingComputerOptions = false

    var body: some View {
        GeometryReader { geometry in
            if let position = store.position, let game = store.game {
                let horizontal = geometry.size.width > geometry.size.height
                Group {
                    if #available(iOS 27.1, *), !geometry.reservedRegions(kind: .division).isEmpty {
                        ArrangementView {
                            fittedBoard(position)
                        } secondary: {
                            sideControls(position, game: game, compact: dynamicType.isAccessibilitySize)
                                .padding(.horizontal, 8)
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                        }
                        .arrangementViewStyle(.split)
                    } else if horizontal {
                        HStack(spacing: 20) {
                            fittedBoard(position)
                            sideControls(position, game: game, compact: true)
                                .frame(width: min(360, geometry.size.width * 0.44))
                        }
                    } else {
                        VStack(spacing: 12) {
                            status(position, compact: dynamicType.isAccessibilitySize)
                            GameBoardColumn {
                                if !dynamicType.isAccessibilitySize { players(position, game: game) }
                                else { Color.clear.frame(height: 0) }
                                board(position)
                                VStack(spacing: 12) {
                                    controls(position)
                                    if !dynamicType.isAccessibilitySize { phaseNote(position) }
                                }
                            }
                        }
                    }
                }
                .padding(12).frame(maxWidth: 1120).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }.background(Color.limestone)
        .gameNotice(store, visible: !hasPresentedSheet && !store.hasUnacknowledgedResult)
        .fullScreenCover(isPresented: Binding(
            get: { store.hasUnacknowledgedResult && !hasPresentedSheet },
            set: { if !$0 { store.acknowledgeResult() } }
        )) {
            if let position = store.position {
                GameResultView(position: position) { store.acknowledgeResult() }
                    .presentationBackground(.clear)
            }
        }
        .navigationTitle(L10n.text("app_name")).navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if #available(iOS 27.1, *), usesCompactSideToolbar {
                ToolbarOverflowMenu { gameOptions }
                if let position = store.position {
                    ToolbarItemGroup(placement: .bottomBar) { actionButtons(position) }
                }
            } else {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu { gameOptions } label: {
                        Label(L10n.text("game_options"), systemImage: "ellipsis")
                    }.accessibilityIdentifier("game_options")
                }
            }
        }
        .sheet(isPresented: $showingNetwork) {
            if let network = store.network {
                NetworkConnectionView(session: network, store: store)
            }
        }
        .sheet(isPresented: $showingHistory) { HistoryView(game: store.game, position: store.position) }
        .sheet(isPresented: $showingRules) { RulesView(variant: store.game?.settings.variant ?? .classic) }
        .sheet(isPresented: $showingNewGame) {
            NewGameView(hasOngoingGame: store.hasOngoingGame, initialSettings: preferences.newGameSettings,
                            recommendedLevel: store.recommendedLevel, startNetwork: store.adoptNetwork) { store.start($0) }
        }
        .sheet(isPresented: $showingMoves) { LegalMovesView(store: store) }
        .sheet(isPresented: $showingDisplayOptions) { DisplayOptionsView() }
        .sheet(isPresented: $showingComputerOptions) {
            if let game = store.game {
                ComputerOptionsView(settings: game.settings, fixedLevel: preferences.lastComputerLevel,
                                    recommendedLevel: store.recommendedLevel, apply: store.updateComputerSettings)
            }
        }
        .sheet(isPresented: $showingHintExplanation) {
            if let explanation = store.hintExplanation {
                ReadingSheet(title: L10n.text("hint_explanation"), text: explanation.text, compactHeight: 380)
            }
        }
        .onAppear { store.resumeComputer(); store.network?.reconnect() }
        .onDisappear {
            store.suspend()
            // Covering the finished board must not interrupt the final peer acknowledgement.
            if !store.hasUnacknowledgedResult || hasPresentedSheet { store.network?.pause() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.resumeComputer(); store.network?.reconnect() }
            else { store.suspend(); if phase == .background { store.network?.pause() } }
        }
        .sensoryFeedback(.selection, trigger: store.game?.moves.count ?? 0)
    }
    @ViewBuilder private var gameOptions: some View {
        Section {
            Button(L10n.text("new_game"), systemImage: "plus") { showingNewGame = true }
            if store.network != nil {
                Button(L10n.text("network_connection"), systemImage: "wifi") { showingNetwork = true }
            }
            if store.game?.settings.opponent == .computer && store.hasOngoingGame {
                Button(L10n.text("computer_options"), systemImage: "slider.horizontal.3") { showingComputerOptions = true }
            }
        }
        Section {
            Button(L10n.text("display_options"), systemImage: "paintpalette") { showingDisplayOptions = true }
            Button(L10n.text("legal_moves"), systemImage: "square.grid.3x3") { showingMoves = true }
                .disabled(!store.isHumanTurn || store.isThinking)
            Button(L10n.text("rules"), systemImage: "book.closed") { showingRules = true }
        }
    }
    private var hasPresentedSheet: Bool {
        showingHistory || showingRules || showingNewGame || showingMoves || showingHintExplanation ||
        showingDisplayOptions || showingComputerOptions || showingNetwork
    }
    private func sideControls(_ position: Position, game: SavedGame, compact: Bool) -> some View {
        VStack(spacing: 20) {
            status(position, compact: compact)
            if !dynamicType.isAccessibilitySize { players(position, game: game) }
            VStack(spacing: 12) {
                controls(position)
                if !dynamicType.isAccessibilitySize { phaseNote(position) }
            }
        }.frame(maxWidth: 420)
    }
    private func status(_ position: Position, compact: Bool) -> some View {
        VStack(spacing: 4) {
            ZStack {
                let message = statusText(position, compact: compact)
                (position.isOver ? Text(Image(systemName: "flag.checkered")) + Text(" " + message) : Text(message))
                    .font(.system(.title2, design: .serif).weight(.medium))
                    .lineLimit(dynamicType.isAccessibilitySize ? 2 : 1, reservesSpace: true).minimumScaleFactor(0.65).multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 44).padding(.horizontal, 24)
                    .accessibilityIdentifier("game_status")
                    .accessibilityLabel(message)
                    .opacity(compact && store.hint != nil && !store.searchProgress.isVisible ? 0 : 1)
                    .accessibilityHidden(compact && store.hint != nil && !store.searchProgress.isVisible)
                    .overlay(alignment: .trailing) {
                        if store.searchProgress.isVisible {
                            ProgressView().controlSize(.small).frame(width: 24)
                                .accessibilityLabel(L10n.text(store.activity == .hint ? "hint_thinking" : "computer_turn"))
                                .accessibilityIdentifier("search_progress")
                        }
                    }
                if compact, store.hint != nil, !store.searchProgress.isVisible { hintLine }
            }
            if !compact {
                ZStack {
                    Text(instruction(position)).font(.subheadline).foregroundStyle(Color.quietInk)
                        .lineLimit(2, reservesSpace: true).multilineTextAlignment(.center)
                        .opacity(store.hint != nil && !store.searchProgress.isVisible ? 0 : 1)
                        .accessibilityHidden(store.hint != nil && !store.searchProgress.isVisible)
                    if store.hint != nil, !store.searchProgress.isVisible { hintLine }
                }.frame(maxWidth: .infinity, minHeight: 44)
            }
        }.foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
    }
    private var hintLine: some View {
        HStack(spacing: 4) {
            Text(L10n.format("hint_move", store.hint?.notation ?? ""))
                .font(.subheadline).multilineTextAlignment(.center).lineLimit(2)
                .accessibilityIdentifier("hint_suggestion")
            Button { showingHintExplanation = true } label: {
                Image(systemName: "info.circle").font(.system(size: 20)).frame(width: 44, height: 44)
            }.buttonStyle(.plain).accessibilityLabel(L10n.text("hint_explanation"))
                .accessibilityIdentifier("hint_explanation")
                .disabled(store.hintExplanation == nil)
        }.frame(maxWidth: .infinity, minHeight: 44).foregroundStyle(palette.color)
    }
    private func statusText(_ position: Position, compact: Bool) -> String {
        if position.isOver {
            return position.outcome == "draw" ? L10n.text("draw") : L10n.format("wins", L10n.text(position.winner == 0 ? "white" : "black"))
        }
        if let network = store.network, !network.isConnected { return L10n.text("network_paused") }
        if let network = store.network {
            if network.phase == .synchronizing { return L10n.text("network_sync") }
            if !network.canPlay { return L10n.text("network_opponent_turn") }
        }
        if store.activity == .hint && store.searchProgress.isVisible { return L10n.text("hint_thinking") }
        if store.activity == .computer { return L10n.text("computer_turn") }
        if position.action == 2 {
            if position.lastTurn.last?.kind == 2 {
                return L10n.text(position.side == 0 ? "white_captures_again" : "black_captures_again")
            }
            if compact { return L10n.text(position.side == 0 ? "white_captures" : "black_captures") }
            return L10n.text("mill_formed")
        }
        if store.network != nil { return L10n.text("your_turn") }
        if store.game?.settings.opponent == .computer && position.side == 0 { return L10n.text("your_turn") }
        return L10n.format("side_to_move", L10n.text(position.side == 0 ? "white" : "black"))
    }
    private func instruction(_ position: Position) -> String {
        if position.isOver { return L10n.text("game_finished") }
        if let network = store.network {
            if !network.isConnected { return L10n.text("network_resume_help") }
            if network.phase == .synchronizing { return L10n.text("network_connecting") }
            if !store.isHumanTurn { return L10n.format("network_you_are", L10n.text(network.identity?.side == 0 ? "white" : "black")) }
        }
        if store.activity == .computer {
            return L10n.text(position.action == 2 ? "computer_capture" : "computer_considers")
        }
        if store.activity == .hint && store.searchProgress.isVisible { return L10n.text("hint_considers") }
        if let hint = store.hint { return L10n.format("hint_move", hint.notation) }
        if position.action == 2 { return L10n.text(preferences.showLegalMoves ? "capture_instruction" : "capture_unmarked") }
        if store.selectedNode != nil { return L10n.text(preferences.showLegalMoves ? "destination_instruction" : "destination_unmarked") }
        if preferences.showLastMove, store.game?.settings.opponent == .computer, store.game?.moves.last?.side == 1,
           !position.lastTurn.isEmpty {
            let actions = position.lastTurn.map { action in
                let target = position.nodes[action.to].label
                switch action.kind {
                case 0: return L10n.format("last_placed_at", target)
                case 1: return "\(position.nodes[action.from].label) → \(target)"
                default: return L10n.format("last_removed_at", target)
                }
            }.joined(separator: " · ")
            return L10n.format("computer_did", actions)
        }
        let canPlace = position.legal.contains { $0.kind == 0 }
        let canMove = position.legal.contains { $0.kind == 1 }
        if canPlace && canMove { return L10n.text("lasker_instruction") }
        return L10n.text(canMove ? "move_instruction" : "place_instruction")
    }
    private func fittedBoard(_ position: Position) -> some View {
        GeometryReader { geometry in
            let side = max(0, min(geometry.size.width, geometry.size.height, 700))
            board(position).frame(width: side, height: side)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    private func board(_ position: Position) -> some View {
        BoardView(position: position, moves: store.game?.moves, animateStones: preferences.animateStones,
                  selected: store.selectedNode, hint: store.hint,
                  recentActions: preferences.showLastMove ? position.lastTurn : [], showLegalMoves: preferences.showLegalMoves,
                  interactive: store.isHumanTurn && !store.isThinking, tap: store.tap, play: store.play)
            .id(store.boardID)
    }
    private func players(_ position: Position, game: SavedGame) -> some View {
        HStack(spacing: 12) {
            player(0, position: position, game: game)
            Spacer(minLength: 0)
            player(1, position: position, game: game)
        }.fixedSize(horizontal: false, vertical: true)
    }
    private func player(_ side: Int, position: Position, game: SavedGame) -> some View {
        HStack(spacing: 6) {
            Stone(side: side, selected: position.side == side && !position.isOver, size: 24)
            Text(L10n.format("reserve_count", position.hand[side])).font(.caption).lineLimit(1)
        }
        .foregroundStyle(Color.quietInk)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.format("side_counts", L10n.text(side == 1 && game.settings.opponent == .computer ? "computer" : side == 0 ? "white" : "black"), position.onBoard[side], position.hand[side]))
        .accessibilityIdentifier("player_\(side)")
    }
    @ViewBuilder private func controls(_ position: Position) -> some View {
        if !usesCompactSideToolbar {
            HStack(spacing: 0) { actionButtons(position) }
                .background(Color.boardSurface, in: RoundedRectangle(cornerRadius: 18))
        }
    }
    @ViewBuilder private func actionButtons(_ position: Position) -> some View {
        if position.isOver {
            control("play_again", icon: "plus", disabled: false) { showingNewGame = true }
        } else if store.network != nil {
            control("network_connection", icon: "wifi", disabled: false) { showingNetwork = true }
        } else if !store.isHumanTurn && !store.isThinking {
            control("resume_computer", icon: "play.fill", disabled: false) { store.resumeComputer() }
        } else {
            control("undo", icon: "arrow.uturn.backward", disabled: !store.canUndo) { store.undo() }
        }
        if store.network == nil {
            control("hint", icon: "lightbulb", disabled: !store.canHint) { store.toggleHint() }
        }
        if dynamicType.isAccessibilitySize {
            control("legal_moves", icon: "square.grid.3x3", disabled: !store.isHumanTurn || store.isThinking) { showingMoves = true }
        }
        control("history", icon: "list.bullet", disabled: false) { showingHistory = true }
    }
    @ViewBuilder private func control(_ key: String, icon: String, disabled: Bool, action: @escaping () -> Void) -> some View {
        if usesCompactSideToolbar {
            Button(L10n.text(key), systemImage: icon, action: action)
                .disabled(disabled).accessibilityIdentifier(key)
        } else {
            Button(action: action) {
                VStack(spacing: 4) {
                    Image(systemName: icon).font(.system(size: 21))
                    if !dynamicType.isAccessibilitySize { Text(L10n.text(key)).font(.caption).lineLimit(1) }
                }.frame(maxWidth: .infinity).frame(height: 56)
            }.disabled(disabled).accessibilityLabel(L10n.text(key)).accessibilityIdentifier(key)
        }
    }
    private func phaseNote(_ position: Position) -> some View {
        HStack(spacing: 8) {
            Circle().fill(palette.color).frame(width: 5, height: 5)
            Text(L10n.text(position.isOver ? "finished" : position.action == 2 ? "capture_phase" : position.phase == 2 ? "moving_phase" : "placing_phase"))
            Circle().fill(Color.quietInk).frame(width: 3, height: 3).accessibilityHidden(true)
            Text(L10n.moveCount(store.game?.moves.count ?? 0))
        }.font(.caption).foregroundStyle(Color.quietInk).lineLimit(1)
    }
}

private struct GameResultView: View {
    @Environment(\.accentPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicType
    let position: Position
    let close: () -> Void
    var body: some View {
        ZStack {
            Color.black.opacity(0.3).ignoresSafeArea()
            if #available(iOS 27.1, *) {
                ArrangementView {
                    resultCard
                } secondary: {
                    Color.clear
                }
                .arrangementViewStyle(.overlay)
            } else {
                resultCard
            }
        }.accessibilityElement(children: .contain).accessibilityAddTraits(.isModal)
            .accessibilityIdentifier("game_result")
    }
    private var resultCard: some View {
        GeometryReader { geometry in
            ViewThatFits(in: .vertical) {
                card(showEmblem: !dynamicType.isAccessibilitySize || geometry.size.height > 650)
                    .fixedSize(horizontal: false, vertical: true)
                ScrollView { card(showEmblem: false) }
                    .scrollBounceBehavior(.basedOnSize)
            }.frame(maxWidth: 440).padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    private func card(showEmblem: Bool) -> some View {
        VStack(spacing: 22) {
            if showEmblem {
                HStack(spacing: 0) {
                    Image(systemName: "laurel.leading").font(.system(size: 84, weight: .ultraLight))
                    if position.outcome == "draw" {
                        HStack(spacing: -12) { Stone(side: 0, size: 42); Stone(side: 1, size: 42) }
                    } else { Stone(side: position.winner, size: 64) }
                    Image(systemName: "laurel.trailing").font(.system(size: 84, weight: .ultraLight))
                }.foregroundStyle(palette.color).frame(height: 106).accessibilityHidden(true)
            }
            VStack(spacing: 8) {
                Text(L10n.text("game_over")).font(.subheadline).foregroundStyle(Color.quietInk)
                Text(position.outcome == "draw" ? L10n.text("draw") : L10n.format("wins", L10n.text(position.winner == 0 ? "white" : "black")))
                    .font(.system(.title, design: .serif).weight(.medium)).foregroundStyle(Color.ink)
            }.multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            Button(L10n.text("view_board"), action: close).buttonStyle(PrimaryButton())
                .accessibilityIdentifier("result_done")
        }.padding(28).frame(maxWidth: .infinity)
            .background(Color.limestone, in: RoundedRectangle(cornerRadius: 30))
            .overlay { RoundedRectangle(cornerRadius: 30).strokeBorder(palette.color.opacity(0.2), lineWidth: 1) }
            .shadow(color: .black.opacity(0.15), radius: 24, y: 10)
    }
}

/// The reserve row and controls share the board's width. The square sits
/// halfway between them, including when height rather than width limits it.
private struct GameBoardColumn: Layout {
    private let gap: CGFloat = 12

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        CGSize(width: proposal.width ?? 700, height: proposal.height ?? 700)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 3 else { return }
        let width = min(bounds.width, 700)
        let textProposal = ProposedViewSize(width: width, height: nil)
        let reserveHeight = subviews[0].sizeThatFits(textProposal).height
        let footerHeight = subviews[2].sizeThatFits(textProposal).height
        let side = max(0, min(width, bounds.height - reserveHeight - footerHeight - gap * 2))
        let centerY = (bounds.minY + reserveHeight + bounds.maxY - footerHeight) / 2
        subviews[0].place(at: CGPoint(x: bounds.midX, y: bounds.minY), anchor: .top,
                          proposal: ProposedViewSize(width: side, height: reserveHeight))
        subviews[1].place(at: CGPoint(x: bounds.midX, y: centerY), anchor: .center,
                          proposal: ProposedViewSize(width: side, height: side))
        subviews[2].place(at: CGPoint(x: bounds.midX, y: bounds.maxY), anchor: .bottom,
                          proposal: ProposedViewSize(width: side, height: footerHeight))
    }
}
