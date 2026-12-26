// SPDX-License-Identifier: AGPL-3.0-or-later
import SwiftUI

struct NewGameView: View {
    @Environment(\.accentPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicType
    @Environment(AppPreferences.self) private var preferences
    let hasOngoingGame: Bool
    let recommendedLevel: Int
    let start: (GameSettings) -> Void
    let startNetwork: (LocalMatchSession) -> Bool
    @State private var network = LocalMatchSession()
    @State private var showingNetwork = false
    @State private var adoptedNetwork = false
    @State private var settings: GameSettings
    @State private var confirmsReplacement = false
    @State private var expanded = false

    init(hasOngoingGame: Bool, initialSettings: GameSettings, recommendedLevel: Int, startNetwork: @escaping (LocalMatchSession) -> Bool, start: @escaping (GameSettings) -> Void) {
        self.hasOngoingGame = hasOngoingGame
        self.recommendedLevel = recommendedLevel
        self.start = start
        self.startNetwork = startNetwork
        _settings = State(initialValue: initialSettings)
    }
    private var sheetHeight: CGFloat {
        if dynamicType.isAccessibilitySize { return 760 }
        return expanded ? 792 : 582
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                if showingNetwork {
                    NetworkLobbyView(session: network, variant: settings.variant).frame(maxHeight: .infinity)
                } else {
                    GameSetupEditor(settings: $settings, expanded: $expanded, recommendedLevel: recommendedLevel)
                    Button {
                        if hasOngoingGame { confirmsReplacement = true }
                        else { begin() }
                    } label: {
                        ZStack {
                            // Keep the same button height in every opponent mode and on confirmation.
                            Text(L10n.text("start_game")).hidden().accessibilityHidden(true)
                            Text(L10n.text("network_continue")).hidden().accessibilityHidden(true)
                            Text(L10n.text(settings.opponent == .network ? "network_continue" : "start_game"))
                        }.font(.headline).multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity)
                            .padding(.vertical, 12).foregroundStyle(Color("AccentContent"))
                            .background(palette.color, in: RoundedRectangle(cornerRadius: 16))
                    }.buttonStyle(.plain).accessibilityIdentifier("start_game")
                }
            }.padding(16).frame(maxWidth: 760).frame(maxWidth: .infinity)
                .background(Color.limestone)
                .navigationTitle(L10n.text("new_game")).navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button(L10n.text("cancel")) { dismiss() }.tint(.ink) } }
        }
        .alert(L10n.text("replace_ongoing_game"), isPresented: $confirmsReplacement) {
            Button(L10n.text("cancel"), role: .cancel) {}
            Button(L10n.text("replace_confirm"), role: .destructive) { begin() }
        } message: {
            Text(L10n.text(settings.opponent == .network ? "replace_network_message" : "replace_game_message"))
        }
        .onChange(of: network.hasStarted) { _, started in
            if started && !adoptedNetwork {
                adoptedNetwork = true
                dismiss()
            }
        }
        .onDisappear { if !adoptedNetwork && !network.hasStarted { network.stop() } }
        .onChange(of: settings) { _, _ in confirmsReplacement = false }
        .onChange(of: hasOngoingGame) { _, _ in confirmsReplacement = false }
        .presentationDetents([dynamicType.isAccessibilitySize ? .large : .height(sheetHeight)])
        .presentationSizing(SettingsSheetSizing(height: sheetHeight))
    }
    private func begin() {
        if settings.opponent == .network {
            network.onStart = startNetwork
            showingNetwork = true
            return
        }
        if settings.opponent == .computer { preferences.rememberComputerSettings(settings) }
        start(settings)
        dismiss()
    }
}
