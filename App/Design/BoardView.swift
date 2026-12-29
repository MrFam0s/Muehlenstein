// SPDX-License-Identifier: AGPL-3.0-or-later
import SwiftUI

struct BoardView: View {
    @Environment(\.accentPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private struct StoneDrag {
        let origin: Int
        let translation: CGSize
    }

    @GestureState private var drag: StoneDrag?
    @Namespace private var boardSpace
    let position: Position
    var moves: [MoveRecord]? = nil
    var animateStones = true
    var selected: Int? = nil
    var hint: EngineAction? = nil
    var recentActions: [EngineAction] = []
    var showLegalMoves = true
    var interactive = true
    var tap: (Int) -> Void = { _ in }

    var play: (EngineAction) -> Void = { _ in }

    private func coordinate(_ value: Double, size: CGFloat) -> CGFloat {
        // Preserve node identity; spread nested squares evenly for finger targets.
        let distance = abs(value - 0.5)
        let remapped = distance < 0.01 ? 0 : 0.15 + (distance - 0.2) * 1.4
        return size * (0.5 + (value < 0.5 ? -remapped : remapped))
    }
    private func point(_ node: Int, size: CGFloat) -> CGPoint {
        let n = position.nodes[node]
        return CGPoint(x: coordinate(n.x, size: size), y: coordinate(n.y, size: size))
    }
    private func moveGesture(from origin: Int, size: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 7, coordinateSpace: .named(boardSpace))
            .updating($drag) { value, state, _ in
                state = StoneDrag(origin: origin, translation: value.translation)
            }
            .onEnded { value in
                // Only a drop close to a real board point counts. Dropping near an
                // occupied or unreachable point never redirects to a legal neighbor.
                let radius = min(22, size * 0.07)
                let target = position.nodes.compactMap { node -> (id: Int, distance: CGFloat)? in
                    let center = point(node.id, size: size)
                    let distance = hypot(center.x - value.location.x, center.y - value.location.y)
                    return distance < radius ? (node.id, distance) : nil
                }.min { $0.distance < $1.distance }
                guard interactive, let target,
                      let move = position.legal.first(where: { $0.kind == 1 && $0.from == origin && $0.to == target.id })
                else { return }
                play(move)
            }
    }

    private func stoneCenter(_ node: Int, size: CGFloat) -> CGPoint {
        let center = point(node, size: size)
        guard let drag, drag.origin == node else { return center }
        return CGPoint(x: center.x + drag.translation.width, y: center.y + drag.translation.height)
    }

    private var activeOrigin: Int? { drag?.origin ?? selected }

    private func destination(_ node: Int) -> Bool {
        guard interactive, showLegalMoves else { return false }
        return position.legal.contains { a in
            if a.kind == 0 { return activeOrigin == nil && a.to == node }
            if a.kind == 2 { return a.to == node }
            return a.kind == 1 && a.from == activeOrigin && a.to == node
        }
    }
    private func recentValue(_ node: Int) -> String {
        if recentActions.contains(where: { $0.kind == 2 && $0.to == node }) { return L10n.text("last_captured") }
        if recentActions.contains(where: { $0.kind == 1 && $0.from == node }) { return L10n.text("last_origin") }
        if recentActions.contains(where: { $0.kind != 2 && $0.to == node }) { return L10n.text("last_destination") }
        return ""
    }
    private func accessibilityValue(_ node: Int) -> String {
        let suggestion = hint.flatMap { $0.to == node ? L10n.format("history_hint", $0.notation) : nil }
        return [selected == node ? L10n.text("selected") : "", suggestion ?? "",
                destination(node) ? L10n.text(position.action == 2 ? "capturable_stone" : "legal_target") : "", recentValue(node)]
            .filter { !$0.isEmpty }.joined(separator: ", ")
    }
    var body: some View {
        GeometryReader { geo in
            let size = geo.size.width
            let pieces = BoardPiece.layout(position: position, moves: moves)
            ZStack {
                RoundedRectangle(cornerRadius: 26).fill(Color.boardSurface)
                Path { path in
                    for edge in position.edges {
                        path.move(to: point(edge[0], size: size))
                        path.addLine(to: point(edge[1], size: size))
                    }
                }.stroke(Color.boardLine, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                Path { path in
                    for action in recentActions where action.kind == 1 {
                        path.move(to: point(action.from, size: size))
                        path.addLine(to: point(action.to, size: size))
                    }
                }.stroke(palette.color, style: StrokeStyle(lineWidth: 2, dash: [4, 5]))
                    .allowsHitTesting(false).accessibilityHidden(true)
                ForEach(position.nodes) { node in
                    Circle().fill(Color.boardLine).frame(width: 5, height: 5)
                        .position(point(node.id, size: size))
                }.allowsHitTesting(false).accessibilityHidden(true)
                ForEach(position.nodes) { node in
                    let stone = position.board[node.id]
                    Button { tap(node.id) } label: {
                        ZStack {
                            Color.clear
                            if recentActions.contains(where: { $0.kind != 2 && $0.to == node.id }) {
                                Circle().strokeBorder(palette.color, lineWidth: 2).frame(width: 43, height: 43)
                            }
                            if recentActions.contains(where: { $0.kind == 1 && $0.from == node.id }) {
                                Circle().strokeBorder(palette.color, style: StrokeStyle(lineWidth: 1.5, dash: [2, 3])).frame(width: 23, height: 23)
                            }
                            if recentActions.contains(where: { $0.kind == 2 && $0.to == node.id }) {
                                Circle().fill(Color.boardSurface).frame(width: 23, height: 23)
                                Image(systemName: "xmark").font(.system(size: 12, weight: .medium)).foregroundStyle(palette.color)
                            }
                            if destination(node.id), stone == 0, activeOrigin == nil, hint?.to != node.id {
                                Circle().fill(palette.color).frame(width: 9, height: 9)
                            } else if stone == 0 && (destination(node.id) || hint?.to == node.id) {
                                Circle().strokeBorder(palette.color, lineWidth: 2)
                                    .frame(width: 22, height: 22)
                            }
                        }.frame(width: 44, height: 44).contentShape(Circle())
                    }
                    .buttonStyle(BoardPointStyle())
                    .highPriorityGesture(moveGesture(from: node.id, size: size), isEnabled:
                        interactive && !position.isOver && position.legal.contains { $0.kind == 1 && $0.from == node.id })
                    .disabled(!interactive || position.isOver)
                    .accessibilityLabel("\(node.label), \(L10n.text(stone == 0 ? "empty" : stone == 1 ? "white" : "black"))")
                    .accessibilityValue(accessibilityValue(node.id))
                    .accessibilityIdentifier("node_\(node.label)")
                    .position(point(node.id, size: size))
                }
                .id(position.fen) // Cancel touches that began on an earlier position.
                // Only this visual layer animates. Board coordinates, buttons and game state
                // update immediately, so a transition never queues or blocks a player's input.
                ZStack {
                    ForEach(pieces) { piece in
                        Stone(side: piece.side, size: min(32, size * 0.09))
                            .overlay {
                                if hint?.to == piece.node {
                                    Circle().strokeBorder(palette.stoneMark(side: piece.side),
                                                          style: StrokeStyle(lineWidth: 2, dash: [3, 3]))
                                        .frame(width: 22, height: 22)
                                }
                            }
                            .position(stoneCenter(piece.node, size: size))
                            .transition(.opacity)
                            .zIndex(drag?.origin == piece.node ? 2 : position.lastTurn.contains { $0.kind == 1 && $0.to == piece.node } ? 1 : 0)
                    }
                }.frame(width: size, height: size)
                    .animation(animateStones && !reduceMotion ? .easeInOut(duration: 0.32) : nil, value: pieces)
                    .animation(drag == nil && animateStones && !reduceMotion ? .easeOut(duration: 0.18) : nil,
                               value: drag?.origin)
                    .allowsHitTesting(false).accessibilityHidden(true)
                // Capture choices belong to fixed board coordinates: the glow
                // disappears immediately on capture, without following a fading stone.
                ZStack {
                    ForEach(pieces) { piece in
                        if position.action == 2, destination(piece.node) {
                            Circle().strokeBorder(palette.stoneMark(side: piece.side), lineWidth: 2.5)
                                .frame(width: min(32, size * 0.09) + 8, height: min(32, size * 0.09) + 8)
                                .shadow(color: palette.stoneMark(side: piece.side).opacity(0.65), radius: 4)
                                .position(point(piece.node, size: size))
                        }
                    }
                }.transaction { $0.animation = nil }
                    .allowsHitTesting(false).accessibilityHidden(true)
                // Selection belongs to the fixed board, not the animated stone. Remove it
                // immediately when a move starts, without a fading or travelling ring.
                ZStack {
                    if drag == nil, let selected {
                        Circle().strokeBorder(palette.color, lineWidth: 2)
                            .frame(width: min(32, size * 0.09) + 8, height: min(32, size * 0.09) + 8)
                            .position(point(selected, size: size))
                    }
                }.transaction { $0.animation = nil }
                    .allowsHitTesting(false).accessibilityHidden(true)
            }.coordinateSpace(name: boardSpace)
        }.aspectRatio(1, contentMode: .fit)
    }
}

// Keep board marks opaque when interaction is disabled (AI turn / illustration).
private struct BoardPointStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label }
}
