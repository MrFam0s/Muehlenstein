// SPDX-License-Identifier: AGPL-3.0-or-later
import XCTest
import UIKit

final class MuehlensteinUITests: XCTestCase {
    @MainActor func testLaskerOnlyOffersMovesThatCanBePlayed() {
        let app = launch()
        app.buttons["new_game"].tap()
        app.buttons["opponent_local"].tap()
        app.buttons["variant_lasker"].tap()
        app.buttons["start_game"].tap()
        let place = app.staticTexts["Setze einen Stein auf einen freien Punkt."]
        XCTAssertTrue(place.waitForExistence(timeout: 3))
        app.buttons["node_a7"].tap()
        XCTAssertTrue(place.exists)
        app.buttons["node_g7"].tap()
        XCTAssertTrue(app.staticTexts["Setze einen Stein oder wähle einen eigenen zum Ziehen."].exists)
    }

    @MainActor func testMorabarabaSecondCaptureSurvivesRelaunch() {
        let app = networkTestApp()
        app.launch()
        app.buttons["new_game"].tap()
        app.buttons["opponent_local"].tap()
        app.buttons["variant_morabaraba"].tap()
        app.buttons["start_game"].tap()
        for node in ["b6", "a7", "f6", "g7", "d7", "a1", "d5", "g1", "d6", "a7"] {
            app.buttons["node_" + node].tap()
        }
        let again = app.staticTexts["Weiß nimmt einen weiteren schwarzen Stein."]
        XCTAssertTrue(again.exists)
        app.terminate()
        app.launch()
        app.buttons["continue_game"].tap()
        XCTAssertTrue(again.waitForExistence(timeout: 3))
        app.buttons["node_g7"].tap()
        XCTAssertTrue(app.staticTexts["Schwarz ist am Zug."].exists)
        app.buttons["undo"].tap()
        XCTAssertTrue(again.exists)
    }

    @MainActor func testHistoryKeepsSelectedMoveAfterReturningFromReplay() {
        let app = XCUIApplication()
        let played = "g4,f2,e5,e3,a7,a4,g7,d5,d7,xe3,g1,d2,b4,c4,f4,f6,d6,d1,d3,e5-e4,d3-c3,e4-e3,c3-d3,e3-e4,d3-e3,e4-e5,e3-d3,e5-e4"
        app.launchArguments = ["-ui-testing", "-ui-demo", "-ui-moves", played, "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        app.buttons["result_done"].tap()
        app.buttons["history"].tap()
        let move = app.buttons["history_move_27"]
        for _ in 0..<12 where !move.exists && app.buttons["next_page"].isEnabled { app.buttons["next_page"].tap() }
        XCTAssertTrue(move.waitForExistence(timeout: 3))
        move.tap()
        XCTAssertEqual(app.staticTexts["replay_step"].label, "Schritt 28 von 28")
        app.navigationBars["Rückblick"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(move.waitForExistence(timeout: 3))
        app.buttons["Spieldetails"].tap()
        app.buttons["Züge"].tap()
        XCTAssertTrue(move.waitForExistence(timeout: 3))
    }

    @MainActor func testHintTargetIsIdentifiableOnBoardAndInReplay() {
        let app = launch()
        app.buttons["new_game"].tap()
        app.buttons["opponent_local"].tap()
        app.buttons["start_game"].tap()
        app.buttons["hint"].tap()
        let suggestion = app.staticTexts["hint_suggestion"]
        XCTAssertTrue(suggestion.waitForExistence(timeout: 6))
        let node = "node_" + String(suggestion.label.suffix(2))
        XCTAssertTrue((app.buttons[node].value as? String ?? "").contains("Tipp"))
        app.buttons["history"].tap()
        app.buttons["history_hint_0"].tap()
        let target = app.otherElements["replay_board"].buttons[node]
        XCTAssertTrue(target.waitForExistence(timeout: 3))
        XCTAssertTrue((target.value as? String ?? "").contains("Tipp"))
    }

    @MainActor func testFinishedGameAnalysisComparesBoardsAndReturnsToSelectedMove() {
        let app = XCUIApplication()
        let played = "g4,f2,e5,e3,a7,a4,g7,d5,d7,xe3,g1,d2,b4,c4,f4,f6,d6,d1,d3,e5-e4,d3-c3,e4-e3,c3-d3,e3-e4,d3-e3,e4-e5,e3-d3,e5-e4"
        app.launchArguments = ["-ui-testing", "-ui-demo", "-ui-moves", played, "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        app.buttons["result_done"].tap()
        app.buttons["history"].tap()
        app.buttons["history_move_0"].tap()
        app.buttons["analyze_move"].tap()
        let why = app.staticTexts["analysis_explanation"]
        XCTAssertTrue(why.waitForExistence(timeout: 10))
        XCTAssertFalse(why.label.isEmpty)
        let point = app.otherElements["analysis_board"].buttons["node_g4"]
        XCTAssertTrue(point.label.contains("frei"))
        record("Move-Analysis-Comparison", app: app)
        app.buttons["analysis_played"].tap()
        XCTAssertTrue(point.label.contains("Weiß"))
        app.buttons["analysis_suggested"].tap()
        XCTAssertTrue(point.label.contains("frei"))
        app.navigationBars["Zuganalyse"].buttons.element(boundBy: 0).tap()
        XCTAssertEqual(app.staticTexts["replay_step"].label, "Schritt 1 von 28")
        XCTAssertTrue(app.otherElements["replay_board"].buttons["node_g4"].label.contains("Weiß"))
    }

    @MainActor func testInteractiveReplayReviewsHintsAndUndoWithoutChangingGame() {
        let app = launch(demo: true)
        app.buttons["hint"].tap()
        XCTAssertTrue(app.staticTexts["hint_suggestion"].waitForExistence(timeout: 8))
        app.buttons["undo"].tap()
        app.buttons["history"].tap()
        while !app.buttons["history_move_7"].exists && app.buttons["next_page"].isEnabled { app.buttons["next_page"].tap() }
        app.buttons["history_move_7"].tap()
        XCTAssertTrue(app.staticTexts["replay_step"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["analyze_move"].exists)
        XCTAssertEqual(app.staticTexts["replay_step"].label, "Schritt 8 von 10")
        XCTAssertTrue(app.otherElements["replay_board"].buttons["node_d5"].label.contains("Schwarz"))
        XCTAssertFalse(app.otherElements["replay_board"].buttons["node_d5"].isEnabled)
        app.buttons["replay_next"].tap()
        XCTAssertTrue(app.staticTexts["replay_caption"].label.hasPrefix("Tipp"))
        record("Replay-Hint", app: app)
        app.buttons["replay_next"].tap()
        XCTAssertTrue(app.staticTexts["replay_caption"].label.contains("8 → 7"))
        XCTAssertTrue(app.otherElements["replay_board"].buttons["node_d5"].label.contains("frei"))
        XCTAssertFalse(app.buttons["replay_next"].isEnabled)
        record("Replay-Undo", app: app)
        app.buttons["replay_previous"].tap()
        XCTAssertTrue(app.otherElements["replay_board"].buttons["node_d5"].label.contains("Schwarz"))
        app.buttons["replay_first"].tap()
        XCTAssertEqual(app.staticTexts["replay_step"].label, "Schritt 0 von 10")
        XCTAssertFalse(app.buttons["replay_previous"].isEnabled)
        XCTAssertTrue(app.otherElements["replay_board"].buttons["node_a7"].label.contains("frei"))
        app.buttons["replay_last"].tap()
        XCTAssertEqual(app.staticTexts["replay_step"].label, "Schritt 10 von 10")
        app.navigationBars["Rückblick"].buttons.element(boundBy: 0).tap()
        app.buttons["Spieldetails"].tap()
        XCTAssertTrue(app.textViews.firstMatch.value.debugDescription.contains("Tipps genutzt: 1"))
        XCTAssertTrue(app.textViews.firstMatch.value.debugDescription.contains("Rücknahmen: 1"))
        app.buttons["Fertig"].tap()
        XCTAssertTrue(app.buttons["node_d5"].label.contains("frei"))
    }

    @MainActor func testReplayAtLargestTextInLandscape() {
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-demo", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        app.buttons["history"].tap()
        app.buttons["replay_game"].tap()
        for key in ["replay_first", "replay_previous", "replay_next", "replay_last"] { assertVisible(app.buttons[key], in: app) }
        app.buttons["replay_next"].tap()
        XCTAssertEqual(app.staticTexts["replay_step"].label, "Step 1 of 8")
        XCTAssertTrue(app.otherElements["replay_board"].buttons["node_a7"].label.contains("White"))
        record("Replay-Largest-Landscape", app: app)
        XCTAssertEqual(app.scrollViews.count, 0)
    }

    @MainActor func testAssistanceHistoryAndDetailsSurviveRelaunch() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-save", UUID().uuidString, "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        app.buttons["new_game"].tap()
        app.buttons["opponent_local"].tap()
        app.buttons["start_game"].tap()
        app.buttons["hint"].tap()
        XCTAssertTrue(app.staticTexts["hint_suggestion"].waitForExistence(timeout: 8))
        app.buttons["hint"].tap()
        app.buttons["node_a7"].tap()
        app.buttons["undo"].tap()
        app.buttons["history"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["history_hint_0"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["history_undo_2"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["history_move_1"].label.contains("zurückgenommen"))
        record("Assistance-History", app: app)
        app.segmentedControls["history_section"].buttons["Spieldetails"].tap()
        XCTAssertTrue(app.textViews.firstMatch.value.debugDescription.contains("Tipps genutzt: 1"))
        XCTAssertTrue(app.textViews.firstMatch.value.debugDescription.contains("Rücknahmen: 1"))
        record("Assistance-Details", app: app)
        app.terminate(); app.launch()
        app.buttons["continue_game"].tap()
        app.buttons["history"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["history_undo_2"].waitForExistence(timeout: 5))
    }

    @MainActor func testCapturableStonesFollowLegalTargets() {
        let app = launch()
        app.buttons["new_game"].tap()
        app.buttons["opponent_local"].tap()
        app.buttons["start_game"].tap()
        for node in ["c5", "a7", "d5", "d7", "e5"] { app.buttons["node_" + node].tap() }
        XCTAssertFalse((app.buttons["node_a7"].value as? String ?? "").contains("kann entfernt werden"))
        gameOptions(in: app).tap(); app.buttons["Darstellung"].tap()
        toggleSwitch("show_legal", in: app)
        app.buttons["display_done"].tap()
        XCTAssertTrue((app.buttons["node_a7"].value as? String ?? "").contains("kann entfernt werden"))
        XCTAssertTrue((app.buttons["node_d7"].value as? String ?? "").contains("kann entfernt werden"))
        XCTAssertFalse((app.buttons["node_c5"].value as? String ?? "").contains("kann entfernt werden"))
        record("Capture-Targets-Black", app: app)
        app.buttons["node_a7"].tap()
        XCTAssertFalse((app.buttons["node_d7"].value as? String ?? "").contains("kann entfernt werden"))
        for node in ["g7", "b6", "a7"] { app.buttons["node_" + node].tap() }
        // The white mill is protected while b6 can be captured.
        XCTAssertTrue((app.buttons["node_b6"].value as? String ?? "").contains("kann entfernt werden"))
        XCTAssertFalse((app.buttons["node_c5"].value as? String ?? "").contains("kann entfernt werden"))
        record("Capture-Targets-White", app: app)
        gameOptions(in: app).tap(); app.buttons["Darstellung"].tap()
        toggleSwitch("show_legal", in: app); app.buttons["display_done"].tap()
        XCTAssertFalse((app.buttons["node_b6"].value as? String ?? "").contains("kann entfernt werden"))
    }

    @MainActor func testDragMovesOnceAndInvalidDropsLeaveTapPlayAvailable() {
        let app = XCUIApplication()
        let moves = "f2,d6,b6,a4,a1,g1,f4,d2,c4,f6,b4,b2,e4,g4,g7,d5,d7,e5"
        app.launchArguments = ["-ui-testing", "-ui-demo", "-ui-moves", moves,
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        let stone = app.buttons["node_c4"]
        let target = app.buttons["node_c5"]
        XCTAssertTrue(stone.waitForExistence(timeout: 5))
        let center = CGVector(dx: 0.5, dy: 0.5)
        let start = stone.coordinate(withNormalizedOffset: center)
        let end = target.coordinate(withNormalizedOffset: center)
        let midpoint = start.withOffset(CGVector(dx: 0, dy: (end.screenPoint.y - start.screenPoint.y) / 2))
        for invalid in [app.buttons["node_a7"].coordinate(withNormalizedOffset: center), midpoint] {
            start.press(forDuration: 0.1, thenDragTo: invalid)
            XCTAssertTrue(stone.label.contains("Weiß"))
            XCTAssertTrue(target.label.contains("frei"))
        }
        start.press(forDuration: 0.1, thenDragTo: end)
        XCTAssertTrue(stone.label.contains("frei"))
        XCTAssertTrue(target.label.contains("Weiß"))

        // Black can still make the next move using the two original taps.
        app.buttons["node_g1"].tap()
        app.buttons["node_d1"].tap()
        XCTAssertTrue(app.buttons["node_d1"].label.contains("Schwarz"))
        XCTAssertTrue(app.buttons["node_g1"].label.contains("frei"))
        app.buttons["undo"].tap()
        app.buttons["undo"].tap()
        XCTAssertTrue(stone.label.contains("Weiß"))
        XCTAssertTrue(target.label.contains("frei"))
        XCTAssertTrue(app.buttons["node_g1"].label.contains("Schwarz"))
    }

    @MainActor func testGameOverNoticeDismissesAndDoesNotReturnOnRelaunch() {
        let app = XCUIApplication()
        let base = ["-ui-testing", "-ui-save", UUID().uuidString, "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launchArguments = base + ["-ui-demo", "-ui-moves", "d6,a4,g1,d2,f4,b4,c4,d1,d3,f2,b2,a7,a1,g7,d7,d5,e4,g4,e4-e5,d5-c5,e5-d5,xc5,b4-b6"]
        app.launch()
        app.buttons["node_c4"].tap(); app.buttons["node_b4"].tap()
        XCTAssertTrue(app.buttons["result_done"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Weiß gewinnt."].exists)
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Tipps genutzt")).firstMatch.exists)
        record("Result-Card-Win", app: app)
        app.buttons["result_done"].tap()
        XCTAssertTrue(app.buttons["history"].isHittable)
        record("Game-Over-Board", app: app)
        app.terminate(); app.launchArguments = base; app.launch()
        app.buttons["continue_game"].tap()
        XCTAssertTrue(app.buttons["history"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["result_done"].exists)
    }

    @MainActor func testDrawNoticeInEnglishAtLargestText() {
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-demo", "-ui-moves", "g4,f2,e5,e3,a7,a4,g7,d5,d7,xe3,g1,d2,b4,c4,f4,f6,d6,d1,d3,e5-e4,d3-c3,e4-e3,c3-d3,e3-e4,d3-e3,e4-e5,e3-d3,e5-e4", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        XCTAssertTrue(app.buttons["result_done"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["result_done"].isHittable)
        record("Result-Card-Draw-Largest-Landscape", app: app)
        app.buttons["result_done"].tap()
        XCTAssertTrue(app.buttons["history"].isHittable)
    }

    @MainActor func testNewGameModeChangesKeepLayoutAndDisableComputerControls() {
        XCUIDevice.shared.orientation = .portrait
        let app = launch()
        app.buttons["new_game"].tap()
        let slider = app.sliders["difficulty_slider"]
        XCTAssertTrue(slider.waitForExistence(timeout: 5))
        XCTAssertLessThan(app.buttons["variant_lasker"].frame.maxY, slider.frame.minY)
        let ids = ["opponent_computer", "variant_classic", "variant_lasker", "advanced_options", "start_game"]
        let frames = ids.map { app.buttons[$0].frame }
        let sliderFrame = slider.frame
        for mode in ["local", "network", "computer"] {
            app.buttons["opponent_" + mode].tap()
            XCTAssertEqual(slider.isEnabled, mode == "computer")
            XCTAssertEqual(app.buttons["advanced_options"].isEnabled, mode == "computer")
            XCTAssertTrue(app.buttons["variant_lasker"].isEnabled)
            for (id, frame) in zip(ids, frames) {
                XCTAssertEqual(app.buttons[id].frame.minY, frame.minY, accuracy: 1, id)
                XCTAssertEqual(app.buttons[id].frame.height, frame.height, accuracy: 1, id)
            }
            XCTAssertEqual(slider.frame.minY, sliderFrame.minY, accuracy: 1)
            XCTAssertEqual(app.scrollViews.count, 0)
            record("Stable-Setup-" + mode, app: app)
        }
        app.buttons["advanced_options"].tap()
        XCTAssertTrue(app.buttons["algorithm_pvs"].waitForExistence(timeout: 5))
        let expandedTop = app.buttons["opponent_computer"].frame.minY
        let expandedBottom = app.buttons["start_game"].frame.minY
        for mode in ["local", "network", "computer"] {
            app.buttons["opponent_" + mode].tap()
            XCTAssertEqual(app.buttons["algorithm_pvs"].isEnabled, mode == "computer")
            XCTAssertEqual(app.buttons["opponent_computer"].frame.minY, expandedTop, accuracy: 1)
            XCTAssertEqual(app.buttons["start_game"].frame.minY, expandedBottom, accuracy: 1)
            record("Stable-Setup-Expanded-" + mode, app: app)
        }
    }

    // Run these two tests concurrently on separate devices/simulators with NETWORK_E2E=1.
    // They use real Bonjour discovery and encrypted MCSession traffic, never a mock transport.
    @MainActor func testLocalNetworkHostOnSecondSimulator() throws {
        guard ProcessInfo.processInfo.environment["NETWORK_E2E"] == "1" else { throw XCTSkip("Requires the paired network test run") }
        continueAfterFailure = false
        let app = networkTestApp()
        app.launch()
        openNetworkSetup(app)
        app.buttons["network_host"].tap()
        allowLocalNetworkIfRequested()
        record("Network-Host-Waiting", app: app)
        XCTAssertTrue(app.buttons["network_accept"].waitForExistence(timeout: 50))
        record("Network-Invitation", app: app)
        app.buttons["network_accept"].tap()
        XCTAssertTrue(app.staticTexts["game_status"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["hint"].exists)
        playNetworkNode(app, "c5")
        waitForNetworkStone(app, "a7", "Schwarz")
        playNetworkNode(app, "d5")
        waitForNetworkStone(app, "d7", "Schwarz")
        playNetworkNode(app, "e5")
        playNetworkNode(app, "a7")
        waitForNetworkStone(app, "a1", "Schwarz")
        record("Network-Host-Capture", app: app)
        let paused = app.staticTexts["Verbindung unterbrochen"]
        XCTAssertTrue(paused.waitForExistence(timeout: 25))
        app.buttons["network_connection"].tap()
        app.buttons["network_reconnect"].tap()
        XCTAssertTrue(app.staticTexts["network_connected"].waitForExistence(timeout: 30))
        app.buttons["Fertig"].tap()
        playNetworkNode(app, "f6")
        waitForNetworkStone(app, "f4", "Schwarz")
        record("Network-Host-Reconnected", app: app)
    }
    @MainActor func testLocalNetworkGuestOnSecondSimulator() throws {
        guard ProcessInfo.processInfo.environment["NETWORK_E2E"] == "1" else { throw XCTSkip("Requires the paired network test run") }
        continueAfterFailure = false
        let app = networkTestApp()
        app.launch()
        openNetworkSetup(app)
        app.buttons["network_browse"].tap()
        allowLocalNetworkIfRequested()
        let room = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "network_room_")).firstMatch
        XCTAssertTrue(room.waitForExistence(timeout: 35))
        record("Network-Guest-Discovery", app: app)
        room.tap()
        XCTAssertTrue(app.staticTexts["game_status"].waitForExistence(timeout: 25))
        waitForNetworkStone(app, "c5", "Weiß")
        playNetworkNode(app, "a7")
        waitForNetworkStone(app, "d5", "Weiß")
        playNetworkNode(app, "d7")
        waitForNetworkStone(app, "e5", "Weiß")
        waitForNetworkStone(app, "a7", "frei")
        playNetworkNode(app, "a1")
        waitForNetworkStone(app, "a1", "Schwarz")
        record("Network-Guest-Capture", app: app)
        XCUIDevice.shared.press(.home)
        app.terminate()
        app.launch()
        app.buttons["continue_game"].tap()
        waitForNetworkStone(app, "f6", "Weiß", timeout: 40)
        playNetworkNode(app, "f4")
        waitForNetworkStone(app, "f4", "Schwarz")
        record("Network-Guest-Restored", app: app)
    }
    @MainActor func testNetworkSetupFitsAndCancelPreservesSavedGame() {
        let app = launch(demo: true)
        gameOptions(in: app).tap()
        app.buttons["Neue Partie"].tap()
        app.buttons["opponent_network"].tap()
        app.buttons["start_game"].tap()
        app.alerts.buttons["Ersetzen"].tap()
        XCTAssertTrue(app.buttons["network_host"].waitForExistence(timeout: 4))
        assertVisible(app.buttons["network_host"], in: app)
        assertVisible(app.buttons["network_browse"], in: app)
        record("Network-Setup", app: app)
        app.buttons["Abbrechen"].tap()
        XCTAssertTrue(app.buttons["node_a7"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["node_a7"].label.contains("Weiß"))
        XCTAssertTrue(app.buttons["undo"].exists)
    }
    @MainActor private func networkTestApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-save", UUID().uuidString, "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        return app
    }
    @MainActor private func openNetworkSetup(_ app: XCUIApplication) {
        app.buttons["new_game"].tap()
        app.buttons["opponent_network"].tap()
        app.buttons["start_game"].tap()
        XCTAssertTrue(app.buttons["network_host"].waitForExistence(timeout: 5))
    }
    @MainActor private func playNetworkNode(_ app: XCUIApplication, _ node: String) {
        let target = app.buttons["node_" + node]
        // A received stone can appear before the peer acknowledges the new turn.
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: target)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 10), .completed)
        target.tap()
    }
    @MainActor private func allowLocalNetworkIfRequested() {
        let alert = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        if alert.waitForExistence(timeout: 3) {
            let allow = alert.buttons.matching(NSPredicate(format: "label IN %@", ["Allow", "Erlauben", "OK"])).firstMatch
            if allow.exists { allow.tap() }
        }
    }
    @MainActor private func waitForNetworkStone(_ app: XCUIApplication, _ node: String, _ side: String, timeout: TimeInterval = 15) {
        let target = app.buttons["node_" + node]
        let predicate = NSPredicate(format: "label CONTAINS %@", side)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: target)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: timeout), .completed, "\(node) should show \(side)")
    }


    @MainActor func testNewNativeLanguagesAcrossHomeSetupGameAndReading() {
        XCUIDevice.shared.orientation = .portrait
        let cases = [
            ("fr", "fr_FR", "Nouvelle partie", "Commencer la partie", "Terminé", "Affichage", "Muehlenstein ne nécessite"),
            ("es", "es_ES", "Nueva partida", "Empezar partida", "Listo", "Apariencia", "Muehlenstein no requiere"),
            ("ja", "ja_JP", "新しい対局", "対局を始める", "完了", "表示", "Muehlensteinにはアカウント"),
            ("ko", "ko_KR", "새 대국", "대국 시작", "완료", "화면 표시", "Muehlenstein은 계정"),
            ("zh-Hans", "zh_CN", "新对局", "开始对局", "完成", "显示", "Muehlenstein 无需账户"),
            ("zh-Hant", "zh_TW", "新對局", "開始對局", "完成", "顯示", "Muehlenstein 無需帳號")
        ]
        for (language, locale, newGame, start, done, appearance, privacy) in cases {
            let app = XCUIApplication()
            app.launchArguments = ["-ui-testing", "-ui-appearance", "light", "-AppleLanguages", "(\(language))", "-AppleLocale", locale]
            app.launch()
            XCTAssertTrue(app.buttons["new_game"].waitForExistence(timeout: 5))
            XCTAssertEqual(app.buttons["new_game"].label, newGame, language)
            XCTAssertEqual(app.scrollViews.count, 0)
            record("Native-\(language)-Home", app: app)
            app.buttons["learn_rules"].tap()
            XCTAssertTrue(app.textViews.firstMatch.waitForExistence(timeout: 3))
            XCTAssertFalse((app.textViews.firstMatch.value as? String ?? "").contains("Three in a row"))
            record("Native-\(language)-Rules", app: app)
            app.buttons[done].tap()
            app.buttons["about"].tap()
            let privacyTitle = app.buttons["privacy"].label
            app.buttons["privacy"].tap()
            XCTAssertTrue((app.textViews.firstMatch.value as? String ?? "").contains(privacy), language)
            record("Native-\(language)-Privacy", app: app)
            // iPad keeps the underlying home navigation bar in the hierarchy.
            app.navigationBars[privacyTitle].buttons.element(boundBy: 0).tap()
            app.buttons[done].tap()
            app.buttons["new_game"].tap()
            XCTAssertEqual(app.buttons["start_game"].label, start, language)
            showSetupPanel("difficulty", in: app)
            XCTAssertTrue(app.staticTexts["difficulty_value"].label.hasPrefix("1 ·"))
            assertVariantsVisible(app)
            assertVisible(app.buttons["start_game"], in: app)
            XCTAssertEqual(app.scrollViews.count, 0)
            record("Native-\(language)-Setup", app: app)
            showSetupPanel("advanced", in: app)
            assertVisible(app.buttons["algorithm_mtdf"], in: app)
            assertVisible(app.buttons["effort_extended"], in: app)
            assertVisible(app.buttons["start_game"], in: app)
            record("Native-\(language)-Advanced", app: app)
            app.buttons["start_game"].tap()
            XCTAssertTrue(app.buttons["node_a7"].waitForExistence(timeout: 5))
            XCTAssertEqual(app.scrollViews.count, 0)
            app.buttons["hint"].tap()
            XCTAssertTrue(app.staticTexts["hint_suggestion"].waitForExistence(timeout: 8))
            record("Native-\(language)-Game", app: app)
            app.buttons["hint_explanation"].tap()
            XCTAssertTrue(app.textViews.firstMatch.waitForExistence(timeout: 3))
            record("Native-\(language)-Hint", app: app)
            app.buttons[done].tap()
            gameOptions(in: app).tap()
            app.buttons[appearance].tap()
            assertVisible(app.switches["disable_stone_animations"].firstMatch, in: app)
            assertVisible(app.buttons["accent_slate"], in: app)
            XCTAssertEqual(app.scrollViews.count, 0)
            record("Native-\(language)-Appearance", app: app)
            app.terminate()
        }
    }

    @MainActor func testStoreScreenshots() {
        XCUIDevice.shared.orientation = .portrait
        let locales = [("de", "de_DE"), ("en", "en_US"), ("fr", "fr_FR"), ("es", "es_ES"),
                       ("ja", "ja_JP"), ("ko", "ko_KR"), ("zh-Hans", "zh_CN"), ("zh-Hant", "zh_TW")]
        for (language, locale) in locales {
            let app = XCUIApplication()
            app.launchArguments = ["-ui-testing", "-ui-appearance", "light", "-AppleLanguages", "(\(language))",
                                   "-AppleLocale", locale]
            app.launch()
            XCTAssertTrue(app.buttons["new_game"].waitForExistence(timeout: 5))
            record("Store-\(language)-01-Home", app: app)
            app.buttons["new_game"].tap()
            XCTAssertTrue(app.buttons["start_game"].waitForExistence(timeout: 5))
            assertVariantsVisible(app)
            record("Store-\(language)-02-Setup", app: app)
            app.buttons["opponent_network"].tap()
            app.buttons["start_game"].tap()
            XCTAssertTrue(app.buttons["network_host"].waitForExistence(timeout: 5))
            assertVisible(app.buttons["network_host"], in: app)
            assertVisible(app.buttons["network_browse"], in: app)
            record("Store-\(language)-05-Network", app: app)
            app.terminate()
            app.launchArguments += ["-ui-demo"]
            app.launch()
            XCTAssertTrue(app.buttons["node_a7"].waitForExistence(timeout: 5))
            XCTAssertEqual(app.scrollViews.count, 0)
            record("Store-\(language)-03-Game", app: app)
            app.buttons["hint"].tap()
            XCTAssertTrue(app.staticTexts["hint_suggestion"].waitForExistence(timeout: 8))
            XCTAssertFalse(app.progressIndicators["search_progress"].exists)
            record("Store-\(language)-04-Hint", app: app)
            app.terminate()
        }
    }

    @MainActor func testAboutShowsVersionImprintSourceAndBundledNotices() {
        let app = launch()
        app.buttons["about"].tap()
        XCTAssertTrue(app.staticTexts["about_version"].label.contains("Version 1.6.2 · Build 22"))
        XCTAssertTrue(app.scrollViews["about_sections"].exists)
        XCTAssertFalse(app.buttons["next_page"].exists)
        record("About-Overview", app: app)
        app.buttons["imprint"].tap()
        for text in ["Fabian Amos", "Christburger Str. 15/2", "10405 Berlin", "DE272109895", "Entwickelt mit ♥ in Berlin"] {
            XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch.exists)
        }
        XCTAssertTrue(app.descendants(matching: .any)["contact_email"].firstMatch.exists)
        XCTAssertTrue(app.descendants(matching: .any)["website"].firstMatch.exists)
        record("About-Imprint", app: app)
        app.navigationBars["Impressum & Kontakt"].buttons.element(boundBy: 0).tap()
        app.buttons["privacy"].tap()
        XCTAssertGreaterThanOrEqual(app.textViews.count, 3)
        XCTAssertTrue((app.textViews.firstMatch.value as? String)?.contains("kein Benutzerkonto") == true)
        XCTAssertFalse(app.buttons["next_page"].exists)
        record("About-Privacy", app: app)
        let privacy = app.scrollViews["privacy_content"]
        scrollTo(app.staticTexts["Externe Links & Kontakt"], in: privacy)
        privacy.swipeUp()
        record("About-Privacy-End", app: app)
        app.navigationBars["Privatsphäre"].buttons.element(boundBy: 0).tap()
        app.buttons["credits"].tap()
        record("About-Credits", app: app)
        scrollTo(app.descendants(matching: .any)["source_code"].firstMatch, in: app.scrollViews["credits_content"])
        XCTAssertTrue(app.descendants(matching: .any)["source_code"].firstMatch.isHittable)
        XCTAssertTrue(app.descendants(matching: .any)["Sanmill"].firstMatch.exists)
        record("About-Credits-End", app: app)
        app.navigationBars["Herkunft & Quellcode"].buttons.element(boundBy: 0).tap()
        app.buttons["third_party"].tap()
        XCTAssertTrue(app.buttons["license-1"].waitForExistence(timeout: 5))
        app.buttons["license-1"].tap()
        let document = app.textViews["license_document"]
        let notice = document.value as? String ?? ""
        XCTAssertTrue(notice.contains("Sanmill"))
        XCTAssertFalse(notice.contains("###"))
        XCTAssertFalse(notice.contains("**"))
        XCTAssertTrue(notice.contains("https://github.com/official-stockfish/Stockfish/blob/master/AUTHORS"))
        XCTAssertFalse(app.buttons["next_page"].exists)
        document.swipeUp()
        record("About-License-Notice", app: app)
    }

    @MainActor func testLicenseDocumentsReflowAcrossBundledNotices() {
        let app = launch()
        app.buttons["about"].tap()
        app.buttons["license"].tap()
        let document = app.textViews["license_document"]
        XCTAssertTrue((document.value as? String)?.contains("verbatim copies of this license document") == true)
        XCTAssertTrue((document.value as? String)?.contains("software and other kinds of works, specifically designed") == true)
        record("License-AGPL-Reflow", app: app)
        app.navigationBars["GNU AGPL v3"].buttons.element(boundBy: 0).tap()
        app.buttons["third_party"].tap()
        app.buttons["license-2"].tap()
        XCTAssertTrue((document.value as? String)?.contains("preferred form for making modifications, including but not limited") == true)
        record("License-Apache-Reflow", app: app)
        app.navigationBars["arrayvec 0.7.8"].buttons.element(boundBy: 0).tap()
        scrollTo(app.buttons["license-19"], in: app.scrollViews["license_notices"])
        app.buttons["license-19"].tap()
        scrollTo(app.buttons["license-19-12"], in: app.scrollViews["license_notices"])
        app.buttons["license-19-12"].tap()
        XCTAssertTrue((document.value as? String)?.contains("preferred form for making modifications, including but not limited") == true)
        record("License-Rust-Reflow", app: app)
    }

    @MainActor func testLargeTextHintsAndPagedGridsInLandscape() {
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-demo", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        let before = app.buttons["node_a7"].frame
        app.buttons["hint"].tap()
        XCTAssertTrue(app.staticTexts["hint_suggestion"].waitForExistence(timeout: 8))
        assertVisible(app.buttons["hint_explanation"], in: app)
        XCTAssertEqual(app.buttons["node_a7"].frame, before)
        XCTAssertEqual(app.scrollViews.count, 0)
        record("Hint-Largest-Landscape", app: app)
        app.buttons["history"].tap()
        assertVisible(app.buttons["history_move_0"], in: app)
        assertVisible(app.buttons["next_page"], in: app)
        app.buttons["next_page"].tap()
        XCTAssertTrue(app.staticTexts["page_count"].label.hasPrefix("2"))
        XCTAssertEqual(app.scrollViews.count, 0)
        record("History-Largest-Landscape", app: app)
        app.buttons["Fertig"].tap()
        app.buttons["legal_moves"].tap()
        app.buttons["next_page"].tap()
        XCTAssertTrue(app.staticTexts["page_count"].label.hasPrefix("2"))
        let moves = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "legal_action_"))
        for move in moves.allElementsBoundByIndex { assertVisible(move, in: app) }
        assertVisible(app.buttons["next_page"], in: app)
        assertVisible(app.staticTexts["page_count"], in: app)
        XCTAssertEqual(app.scrollViews.count, 0)
        record("Legal-Moves-Largest-Landscape", app: app)
    }

    @MainActor func testCalmHintsHistoryGridAndCompactMovePicker() {
        let app = launch(demo: true)
        XCTAssertFalse(app.buttons["Zugdetails"].exists)
        let board = app.buttons["node_a7"].frame
        app.buttons["hint"].tap()
        XCTAssertTrue(app.staticTexts["hint_suggestion"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.progressIndicators["search_progress"].exists)
        XCTAssertFalse(app.staticTexts["Ein Tipp wird vorbereitet."].exists)
        XCTAssertEqual(app.buttons["node_a7"].frame, board, "A hint must not move the board")
        app.buttons["hint_explanation"].tap()
        XCTAssertTrue((app.textViews.firstMatch.value as? String)?.contains("Zugvorschlag:") == true)
        XCTAssertFalse((app.textViews.firstMatch.value as? String)?.contains("Die Hinweise beschreiben") == true)
        record("Hint-Explanation", app: app)
        app.buttons["Fertig"].tap()
        app.buttons["hint"].tap()
        XCTAssertFalse(app.staticTexts["hint_suggestion"].exists)
        XCTAssertFalse(app.buttons["hint_explanation"].exists)
        XCTAssertEqual(app.buttons["node_a7"].frame, board)
        app.buttons["hint"].tap()
        XCTAssertTrue(app.staticTexts["hint_suggestion"].waitForExistence(timeout: 8))
        XCTAssertEqual(app.buttons["node_a7"].frame, board)
        app.buttons["history"].tap()
        let first = app.buttons["history_move_0"]
        let second = app.buttons["history_move_1"]
        XCTAssertTrue(first.waitForExistence(timeout: 3))
        XCTAssertEqual(first.frame.minY, second.frame.minY, accuracy: 1)
        XCTAssertGreaterThan(second.frame.minX, first.frame.minX)
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCTAssertEqual(first.frame.minY, app.buttons["history_move_2"].frame.minY, accuracy: 1)
        }
        XCTAssertEqual(app.scrollViews.count, 0)
        record("History-Grid", app: app)
        app.buttons["Spieldetails"].tap()
        XCTAssertTrue((app.textViews.firstMatch.value as? String)?.contains("Klassische Mühle") == true)
        record("History-Details", app: app)
        app.buttons["Fertig"].tap()
        gameOptions(in: app).tap()
        app.buttons["Mögliche Züge"].tap()
        let action = app.buttons["legal_action_e5"]
        XCTAssertTrue(action.waitForExistence(timeout: 3))
        assertVisible(action, in: app)
        XCTAssertEqual(app.scrollViews.count, 0)
        record("Compact-Legal-Moves", app: app)
        action.tap()
        XCTAssertFalse(app.navigationBars["Mögliche Züge"].exists)
        XCTAssertTrue(app.buttons["node_e5"].label.contains("Weiß"))
        XCTAssertFalse(app.buttons["hint_explanation"].exists)
    }

    @MainActor func testLevelAndGameDetailsLiveOnlyInHistory() {
        let app = launch()
        app.buttons["new_game"].tap()
        app.buttons["start_game"].tap()
        XCTAssertFalse(app.otherElements["player_1"].label.contains("Stufe"))
        XCTAssertFalse(app.buttons["Zugdetails"].exists)
        record("Symmetric-Game-Header", app: app)
        app.buttons["history"].tap()
        app.buttons["Spieldetails"].tap()
        var details = ""
        for _ in 0..<10 {
            details += (app.textViews.firstMatch.value as? String) ?? ""
            let next = app.buttons.matching(NSPredicate(format: "identifier == %@ AND enabled == true", "next_page")).firstMatch
            if !next.exists { break }
            next.tap()
        }
        XCTAssertTrue(details.contains("Stufe 3"))
        XCTAssertTrue(details.contains("Ausgewogen"))
        XCTAssertTrue(details.contains("Klassische Mühle"))
    }

    // These review runs capture every inspector finding, including native controls.
    // They are evidence collection, not a claim that an empty/heuristic audit certifies WCAG.
    @MainActor func testContrastReviewLight() throws { try captureContrastReview("light") }
    @MainActor func testContrastReviewDark() throws { try captureContrastReview("dark") }
    @MainActor private func captureContrastReview(_ appearance: String) throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-appearance", appearance, "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        var findings: [String] = []
        func capture(_ screen: String) throws {
            try app.performAccessibilityAudit(for: .contrast) { issue in
                findings.append("\(screen): \(issue.element?.label ?? "unknown") · \(String(describing: issue.element?.frame)) · \(issue.detailedDescription)")
                return true // All findings go into the review attachment; none are discarded.
            }
            // Capture after the audit has traversed the screen, so tap feedback has settled.
            record("Contrast-\(appearance)-\(screen)", app: app)
        }
        try capture("Home")
        app.buttons["learn_rules"].tap()
        try capture("Rules")
        app.buttons["Fertig"].tap()
        app.buttons["new_game"].tap()
        assertVariantsVisible(app)
        try capture("Setup")
        showSetupPanel("advanced", in: app)
        try capture("Advanced")
        app.buttons["Abbrechen"].tap()
        app.terminate()
        app.launchArguments += ["-ui-demo"]
        app.launch()
        XCTAssertTrue(app.buttons["node_a7"].waitForExistence(timeout: 5))
        try capture("Game")
        gameOptions(in: app).tap()
        app.buttons["Darstellung"].tap()
        try capture("Appearance")
        app.buttons["display_done"].tap()
        app.buttons["history"].tap()
        try capture("History")
        app.terminate()
        app.launchArguments.removeAll { $0 == "-ui-demo" }
        app.launch()
        app.buttons["new_game"].tap()
        app.buttons["opponent_local"].tap()
        app.buttons["start_game"].tap()
        for coordinate in ["c5", "a7", "d5", "d7", "e5"] { app.buttons["node_\(coordinate)"].tap() }
        XCTAssertTrue(app.staticTexts["Eine Mühle."].exists)
        try capture("Capture-Black-Stones")
        app.buttons["node_a7"].tap()
        for coordinate in ["g7", "b6", "a7"] { app.buttons["node_\(coordinate)"].tap() }
        XCTAssertTrue(app.staticTexts["Eine Mühle."].exists)
        try capture("Capture-White-Stones")
        let report = findings.isEmpty ? "No contrast findings." : findings.joined(separator: "\n")
        print("CONTRAST-REVIEW \(appearance): \(report)")
        let attachment = XCTAttachment(string: report)
        attachment.name = "Contrast-\(appearance)-Findings"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    @MainActor private func launch(demo: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"] + (demo ? ["-ui-demo"] : [])
        app.launch()
        return app
    }
    @MainActor func testAccessibleTargetsAndLabelsHome() throws {
        let app = launch()
        try auditAccessibility(app)
    }
    @MainActor func testAccessibleTargetsAndLabelsSetup() throws {
        let app = launch()
        app.buttons["new_game"].tap()
        app.buttons["advanced_options"].tap()
        record("Audit-Setup-Before", app: app)
        try auditAccessibility(app)
    }
    @MainActor func testAccessibleTargetsAndLabelsGame() throws {
        let app = launch(demo: true)
        XCTAssertTrue(app.buttons["node_a7"].waitForExistence(timeout: 5))
        try auditAccessibility(app)
    }
    @MainActor private func auditAccessibility(_ app: XCUIApplication) throws {
        // Aggregate every finding into one failure to keep the device result export manageable.
        // No findings from these checks are waived. Sheet contrast/font heuristics have
        // unresolved findings documented in VALIDATION; actual font growth is tested below.
        var findings: [String] = []
        for (name, type): (String, XCUIAccessibilityAuditType) in [
            ("elements", .elementDetection), ("targets", .hitRegion),
            ("labels", .sufficientElementDescription), ("traits", .trait)
        ] {
            try app.performAccessibilityAudit(for: type) { issue in
                let message = "\(name): \(issue.compactDescription) · \(issue.element?.label ?? "unknown") · \(issue.element?.identifier ?? "") · \(String(describing: issue.element?.frame)) · \(issue.detailedDescription)"
                print("ACCESSIBILITY: \(message)")
                findings.append(message)
                return true
            }
        }
        XCTAssertTrue(findings.isEmpty, findings.joined(separator: "\n"))
    }
    @MainActor func testSetupTextScalesAtLargestSize() {
        let app = launch()
        app.buttons["new_game"].tap()
        let normal = app.staticTexts["difficulty_value"].frame.height
        app.terminate()
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        app.buttons["new_game"].tap()
        showSetupPanel("difficulty", in: app)
        let enlarged = app.staticTexts["difficulty_value"]
        assertVisible(enlarged, in: app)
        XCTAssertGreaterThan(enlarged.frame.height, normal * 1.8, "The actual rendered type must grow substantially")
        record("Audit-Setup-Largest-Difficulty", app: app)
        showSetupPanel("variant", in: app)
        assertVariantsVisible(app)
        record("Audit-Setup-Largest-Variants", app: app)
        showSetupPanel("advanced", in: app)
        for key in ["algorithm_mtdf", "algorithm_pvs", "effort_standard", "effort_extended"] { assertVisible(app.buttons[key], in: app) }
        record("Audit-Setup-Largest-Advanced", app: app)
    }
    @MainActor func testLocalMillCaptureUndoAndHistory() {
        let app = launch()
        app.buttons["new_game"].tap()
        app.buttons["opponent_local"].tap()
        app.buttons["start_game"].tap()
        XCTAssertTrue(app.buttons["node_c5"].waitForExistence(timeout: 5))
        for coordinate in ["c5", "a7", "d5", "d7", "e5"] { app.buttons["node_\(coordinate)"].tap() }
        XCTAssertTrue(app.staticTexts["Eine Mühle."].exists)
        app.buttons["node_a7"].tap()
        XCTAssertTrue(app.staticTexts["Schwarz ist am Zug."].exists)
        app.buttons["undo"].tap()
        XCTAssertTrue(app.staticTexts["Eine Mühle."].exists)
        app.buttons["history"].tap()
        XCTAssertTrue(app.staticTexts["e5"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["xa7"].exists)
        XCTAssertTrue(app.buttons["history_move_5"].label.contains("zurückgenommen"))
    }
    @MainActor func testComputerRepliesAndUndoReturnsToOpening() {
        let app = launch()
        app.buttons["new_game"].tap()
        app.buttons["start_game"].tap()
        gameOptions(in: app).tap()
        app.buttons["Darstellung"].tap()
        toggleSwitch("show_last", in: app)
        app.buttons["display_done"].tap()
        app.buttons["node_a7"].tap()
        XCTAssertTrue(app.staticTexts["Du bist am Zug."].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Computer:")).firstMatch.exists)
        let marked = app.buttons.matching(NSPredicate(format: "value CONTAINS %@", "Ziel des letzten Zuges"))
        XCTAssertEqual(marked.count, 1)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "Computer-Move-Visible"
        attachment.lifetime = .keepAlways
        add(attachment)
        app.buttons["history"].tap()
        XCTAssertTrue(app.staticTexts["2"].waitForExistence(timeout: 3))
        app.buttons["Fertig"].tap()
        app.buttons["undo"].tap()
        XCTAssertTrue(app.staticTexts["0 Züge"].exists)
    }
    @MainActor func testSavedGameSurvivesRelaunch() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-save", UUID().uuidString, "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        app.buttons["new_game"].tap()
        app.buttons["opponent_local"].tap()
        app.buttons["start_game"].tap()
        app.buttons["node_a7"].tap()
        app.terminate()
        app.launch()
        app.buttons["continue_game"].tap()
        XCTAssertTrue(app.staticTexts["Schwarz ist am Zug."].exists)
        XCTAssertTrue(app.buttons["node_a7"].label.contains("Weiß"))
        app.buttons["undo"].tap()
        XCTAssertTrue(app.staticTexts["0 Züge"].exists)
    }
    @MainActor func testOngoingGameReplacementRequiresConfirmationFromHomeAndBoard() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-save", UUID().uuidString, "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        app.buttons["new_game"].tap()
        app.buttons["opponent_local"].tap()
        app.buttons["start_game"].tap()
        app.buttons["node_a7"].tap()
        app.terminate()
        app.launch()
        app.buttons["new_game"].tap()
        let start = app.buttons["start_game"]
        start.doubleTap()
        XCTAssertTrue(app.alerts.buttons["Ersetzen"].waitForExistence(timeout: 3))
        record("Replace-Game-Confirmation", app: app)
        app.alerts.buttons["Abbrechen"].tap()
        app.navigationBars["Neue Partie"].buttons["Abbrechen"].tap()
        app.buttons["continue_game"].tap()
        XCTAssertTrue(app.buttons["node_a7"].label.contains("Weiß"))
        XCTAssertTrue(app.staticTexts["1 Zug"].exists)
        for fromHome in [true, false] {
            if fromHome {
                app.navigationBars.buttons.element(boundBy: 0).tap()
                app.buttons["new_game"].tap()
            } else {
                app.buttons["node_a7"].tap()
                gameOptions(in: app).tap()
                app.buttons["Neue Partie"].tap()
            }
            XCTAssertEqual(start.label, "Partie beginnen")
            start.tap()
            app.alerts.buttons["Abbrechen"].tap()
            app.buttons["opponent_local"].tap()
            XCTAssertEqual(start.label, "Partie beginnen", "Changing the draft must reset confirmation")
            start.tap()
            app.alerts.buttons["Ersetzen"].tap()
            XCTAssertTrue(app.staticTexts["0 Züge"].waitForExistence(timeout: 3))
            XCTAssertTrue(app.buttons["node_a7"].label.contains("frei"))
        }
    }
    @MainActor func testFinishedGameStartsAgainWithoutReplacementConfirmation() {
        let app = launch()
        // Shortest classic win from offline-games.json (0-loseNoLegalMoves).
        let moves = ["d6", "a4", "g1", "d2", "f4", "b4", "c4", "d1", "d3", "f2", "b2", "a7",
                     "a1", "g7", "d7", "d5", "e4", "g4", "e4-e5", "d5-c5", "e5-d5", "xc5", "b4-b6", "c4-b4"]
        app.buttons["new_game"].tap()
        app.buttons["opponent_local"].tap()
        app.buttons["start_game"].tap()
        // Check both entry points against a real engine-completed game.
        for fromHome in [false, true] {
            for move in moves {
                for node in move.replacingOccurrences(of: "x", with: "").split(separator: "-") {
                    app.buttons["node_\(node)"].tap()
                }
            }
            XCTAssertTrue(app.buttons["result_done"].waitForExistence(timeout: 3))
            app.buttons["result_done"].tap()
            XCTAssertTrue(app.buttons["play_again"].waitForExistence(timeout: 3))
            if fromHome {
                app.navigationBars.buttons.element(boundBy: 0).tap()
                XCTAssertEqual(app.buttons["continue_game"].label, "Partie ansehen")
                app.buttons["new_game"].tap()
            } else {
                app.buttons["play_again"].tap()
            }
            app.buttons["opponent_local"].tap()
            app.buttons["start_game"].tap()
            XCTAssertTrue(app.staticTexts["0 Züge"].waitForExistence(timeout: 3))
            XCTAssertFalse(app.buttons["Laufende Partie ersetzen"].exists)
            XCTAssertTrue(app.buttons["node_a7"].label.contains("frei"))
        }
    }
    @MainActor func testLaskerSelectionLimitsBothTargetsAndTapActions() {
        let app = launch()
        app.buttons["new_game"].tap()
        app.buttons["opponent_local"].tap()
        app.buttons["variant_lasker"].tap()
        app.buttons["start_game"].tap()
        app.buttons["node_a7"].tap()
        app.buttons["node_g7"].tap()
        gameOptions(in: app).tap()
        app.buttons["Darstellung"].tap()
        toggleSwitch("show_legal", in: app)
        app.buttons["display_done"].tap()
        app.buttons["node_a7"].tap()
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "value CONTAINS %@", "mögliches Ziel")).count, 2)
        XCTAssertTrue((app.buttons["node_d7"].value as? String ?? "").contains("mögliches Ziel"))
        XCTAssertTrue((app.buttons["node_a4"].value as? String ?? "").contains("mögliches Ziel"))
        app.buttons["node_g1"].tap()
        XCTAssertTrue(app.staticTexts["2 Züge"].exists)
        XCTAssertTrue(app.buttons["node_g1"].label.contains("frei"))
        app.buttons["node_g1"].tap()
        XCTAssertTrue(app.staticTexts["3 Züge"].exists)
    }

    @MainActor func testLargeCaptureAnnouncesActionAndSide() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-demo", "-ui-moves", "a7,b6,d7,d6,g7",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Weiß nimmt einen schwarzen Stein."].waitForExistence(timeout: 4))
        record("Large-Capture-Instruction", app: app)
        app.buttons["node_b6"].tap()
        XCTAssertTrue(app.staticTexts["Schwarz ist am Zug."].exists)
    }

    @MainActor func testLegalMoveChooserMovesAlreadySelectedLaskerStone() {
        let app = launch()
        app.buttons["new_game"].tap()
        app.buttons["opponent_local"].tap()
        app.buttons["variant_lasker"].tap()
        app.buttons["start_game"].tap()
        app.buttons["node_a7"].tap()
        app.buttons["node_g7"].tap()
        app.buttons["node_a7"].tap() // Already selected, as it may also be after a hint.
        gameOptions(in: app).tap()
        app.buttons["Mögliche Züge"].tap()
        let move = app.buttons["a7-d7"]
        for _ in 0..<12 {
            if move.exists { break }
            guard app.buttons["next_page"].isEnabled else { break }
            app.buttons["next_page"].tap()
        }
        XCTAssertTrue(move.exists)
        move.tap()
        XCTAssertTrue(app.staticTexts["3 Züge"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["node_a7"].label.contains("Weiß"), "The chosen move must vacate its origin")
        XCTAssertTrue(app.buttons["node_d7"].label.contains("Weiß"))
        app.buttons["history"].tap()
        XCTAssertTrue(app.staticTexts["a7-d7"].exists, "The selected move must not become a placement")
    }
    @MainActor func testStoneMovementKeepsBoardTargetsFixedWithAndWithoutAnimation() {
        let app = launch()
        app.buttons["new_game"].tap()
        app.buttons["opponent_local"].tap()
        app.buttons["variant_lasker"].tap()
        app.buttons["start_game"].tap()
        let origin = app.buttons["node_a7"].frame
        let target = app.buttons["node_d7"].frame
        print("MOTION-NODES: \(origin) -> \(target)")
        for node in ["a7", "g7", "a7", "d7"] { app.buttons["node_\(node)"].tap() }
        XCTAssertTrue(app.buttons["node_d7"].label.contains("Weiß"))
        XCTAssertTrue(app.buttons["node_a7"].label.contains("frei"))
        XCTAssertEqual(app.buttons["node_a7"].frame, origin)
        XCTAssertEqual(app.buttons["node_d7"].frame, target)
        app.buttons["undo"].tap()
        XCTAssertTrue(app.buttons["node_a7"].label.contains("Weiß"))
        gameOptions(in: app).tap()
        app.buttons["Darstellung"].tap()
        XCTAssertEqual(app.switches["disable_stone_animations"].firstMatch.value as? String, "0")
        toggleSwitch("disable_stone_animations", in: app)
        record("Stone-Animation-Option", app: app)
        app.buttons["display_done"].tap()
        for node in ["a7", "d7"] { app.buttons["node_\(node)"].tap() }
        XCTAssertTrue(app.buttons["node_d7"].label.contains("Weiß"))
        XCTAssertEqual(app.buttons["node_a7"].frame, origin)
        XCTAssertEqual(app.buttons["node_d7"].frame, target)
        XCTAssertEqual(app.scrollViews.count, 0)
    }
    @MainActor func testPendingCaptureSurvivesBackgroundAndRelaunch() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-save", UUID().uuidString, "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        app.buttons["new_game"].tap()
        app.buttons["opponent_local"].tap()
        app.buttons["start_game"].tap()
        for coordinate in ["c5", "a7", "d5", "d7", "e5"] { app.buttons["node_\(coordinate)"].tap() }
        XCTAssertTrue(app.staticTexts["Eine Mühle."].exists)
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.staticTexts["Eine Mühle."].waitForExistence(timeout: 3))
        app.terminate()
        app.launch()
        app.buttons["continue_game"].tap()
        XCTAssertTrue(app.staticTexts["Eine Mühle."].waitForExistence(timeout: 3))
        app.buttons["node_a7"].tap()
        XCTAssertTrue(app.staticTexts["Schwarz ist am Zug."].exists)
        XCTAssertTrue(app.staticTexts["6 Züge"].exists)
        app.buttons["undo"].tap()
        XCTAssertTrue(app.staticTexts["Eine Mühle."].exists)
        XCTAssertTrue(app.buttons["node_a7"].label.contains("Schwarz"))
    }
    @MainActor func testComputerReplyRemainsSingleAcrossBackgroundAndRelaunch() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-save", UUID().uuidString, "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        app.buttons["new_game"].tap()
        app.buttons["start_game"].tap()
        app.buttons["node_a7"].tap()
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.staticTexts["Du bist am Zug."].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["2 Züge"].exists)
        app.terminate()
        app.launch()
        app.buttons["continue_game"].tap()
        XCTAssertTrue(app.staticTexts["Du bist am Zug."].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["2 Züge"].exists)
        app.buttons["undo"].tap()
        XCTAssertTrue(app.staticTexts["0 Züge"].exists)
    }
    @MainActor func testPreviewScreenshot() {
        let app = launch(demo: true)
        XCTAssertTrue(app.buttons["node_a7"].waitForExistence(timeout: 5))
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "Muehlenstein-Game"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    @MainActor func testEnglishNameAndHomeScreenshot() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Muehlenstein"].exists)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "Muehlenstein-Home-English"
        attachment.lifetime = .keepAlways
        add(attachment)
        app.buttons["about"].tap()
        app.buttons["imprint"].tap()
        XCTAssertTrue(app.staticTexts["Developed with ♥ in Berlin"].exists)
        record("About-Imprint-English", app: app)
    }
    @MainActor private func scrollTo(_ element: XCUIElement, in scrollView: XCUIElement) {
        for _ in 0..<12 {
            if element.exists && element.isHittable { return }
            scrollView.swipeUp()
        }
        XCTAssertTrue(element.isHittable, "Could not scroll to \(element.identifier)")
    }
    @MainActor private func assertVisible(_ element: XCUIElement, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.exists, file: file, line: line)
        XCTAssertTrue(app.windows.firstMatch.frame.insetBy(dx: -1, dy: -1).contains(element.frame), "Clipped: \(element.identifier) \(element.frame)", file: file, line: line)
        XCTAssertTrue(element.isHittable, file: file, line: line)
    }
    @MainActor private func record(_ name: String, app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    @MainActor private func toggleSwitch(_ key: String, in app: XCUIApplication) {
        let toggle = app.switches[key].firstMatch
        let before = toggle.value as? String
        // SwiftUI exposes the whole labelled row as a Switch; its actual control is at the trailing edge.
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0.5))
            .withOffset(CGVector(dx: -25, dy: 0)).tap()
        XCTAssertNotEqual(toggle.value as? String, before)
    }
    @MainActor private func assertFixedBoard(_ app: XCUIApplication) {
        XCTAssertTrue(app.buttons["node_a7"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.scrollViews.count, 0)
        let nodes = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "node_"))
        XCTAssertEqual(nodes.count, 24)
        for node in nodes.allElementsBoundByIndex { assertVisible(node, in: app) }
        for key in ["undo", "hint", "history"] { assertVisible(app.buttons[key], in: app) }
        let before = app.buttons["node_a7"].frame
        app.buttons["node_d1"].press(forDuration: 0.05, thenDragTo: app.buttons["node_d2"])
        XCTAssertEqual(app.buttons["node_a7"].frame, before, "Dragging on the board must not shift the surface")
        app.buttons["node_a1"].tap()
        XCTAssertEqual(app.buttons["node_a7"].frame, before, "A new turn must not move the board")
    }
    @MainActor func testHomeAndSetupFitWithoutScrolling() {
        let app = launch()
        XCTAssertEqual(app.scrollViews.count, 0)
        XCTAssertFalse(app.staticTexts["ZEIT FÜR EINEN GUTEN ZUG"].exists)
        XCTAssertFalse(app.buttons["Darstellung"].exists)
        XCTAssertEqual(app.buttons.matching(identifier: "learn_rules").count, 1)
        assertVisible(app.buttons["new_game"], in: app)
        assertVisible(app.buttons["learn_rules"], in: app)
        assertVisible(app.staticTexts["home_title"], in: app)
        record("Fixed-Home", app: app)
        app.buttons["new_game"].tap()
        XCTAssertEqual(app.scrollViews.count, 0)
        assertVisible(app.buttons["start_game"], in: app)
        assertVariantsVisible(app)
        record("Fixed-Setup", app: app)
    }
    @MainActor private func gameOptions(in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier IN %@",
                                        ["game_options", "BottomOverflowBarButtonItem"])).firstMatch
    }
    @MainActor private func tapGameBack(in app: XCUIApplication) {
        // The Duo's vertical system toolbar exposes Back outside a navigation bar.
        let back = app.descendants(matching: .any)["BackButton"].firstMatch
        if back.exists { back.tap() } else { app.navigationBars.buttons.firstMatch.tap() }
    }
    @MainActor func testDuoBookCentersControlsBesideBoard() throws {
        // Run with the Duo partially open in book posture and DUO_BOOK_E2E=1 in the test runner.
        try XCTSkipUnless(ProcessInfo.processInfo.environment["DUO_BOOK_E2E"] == "1",
                          "Requires an iPhone Duo in book posture")
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = launch(demo: true)
        let first = app.buttons["node_a7"]
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        let board = first.frame.union(app.buttons["node_g1"].frame)
        let status = app.staticTexts["game_status"]
        let count = app.staticTexts["8 Züge"]
        assertVisible(status, in: app)
        assertVisible(count, in: app)
        for key in ["undo", "hint", "history"] {
            let action = app.buttons[key]
            assertVisible(action, in: app)
            XCTAssertGreaterThan(action.frame.minX, board.maxX, key)
        }
        let controls = status.frame.union(count.frame)
        XCTAssertEqual(controls.midY, board.midY, accuracy: 10)
        record("Duo-Book-Centered-Controls", app: app)
    }
    @MainActor func testDuoOuterGameActionsAndReplay() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["DUO_OUTER_E2E"] == "1",
                          "Requires a closed iPhone Duo")
        XCUIDevice.shared.orientation = .portrait
        let app = launch(demo: true)
        let boardEdge = app.buttons["node_g1"].frame.maxX
        for key in ["undo", "hint", "history", "BottomOverflowBarButtonItem"] {
            let action = app.buttons[key]
            assertVisible(action, in: app)
            XCTAssertGreaterThan(action.frame.minX, boardEdge, key)
        }
        gameOptions(in: app).tap()
        app.buttons["Darstellung"].tap()
        app.buttons["display_done"].tap()
        app.buttons["hint"].tap()
        XCTAssertTrue(app.staticTexts["hint_suggestion"].waitForExistence(timeout: 8))
        app.buttons["undo"].tap()
        app.buttons["history"].tap()
        app.buttons["replay_game"].tap()
        app.buttons["replay_next"].tap()
        XCTAssertTrue(app.staticTexts["replay_step"].label.hasPrefix("Schritt 1 von "))
        app.buttons["replay_last"].tap()
        XCTAssertFalse(app.buttons["replay_next"].isEnabled)
        app.buttons["replay_previous"].tap()
        app.buttons["replay_first"].tap()
        XCTAssertFalse(app.buttons["replay_previous"].isEnabled)
        record("Duo-Outer-Replay", app: app)
    }
    @MainActor func testBoardStaysFixedInPortrait() {
        let app = launch(demo: true)
        assertFixedBoard(app)
        let boardCenter = (app.buttons["node_a7"].frame.midY + app.buttons["node_g1"].frame.midY) / 2
        // The active stone's outline can extend beyond the other player's AX frame.
        // Measure the whole reserve row, independent of whose turn it is.
        let reserveBottom = max(app.otherElements["player_0"].frame.maxY,
                                app.otherElements["player_1"].frame.maxY)
        let footer = app.buttons["BottomOverflowBarButtonItem"].exists
            ? app.staticTexts["Setzen"] : app.buttons["undo"]
        XCTAssertGreaterThan(reserveBottom, 0)
        XCTAssertEqual(boardCenter, (reserveBottom + footer.frame.minY) / 2, accuracy: 1,
                       "Center the board between the reserve row and the footer")
        record("Fixed-Game-Portrait", app: app)
        tapGameBack(in: app)
        assertVisible(app.staticTexts["home_title"], in: app)
        record("Home-With-Saved-Game", app: app)
    }
    @MainActor func testBoardAndSetupFitInLandscape() {
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launch(demo: true)
        assertFixedBoard(app)
        record("Fixed-Game-Landscape", app: app)
        tapGameBack(in: app)
        assertVisible(app.buttons["continue_game"], in: app)
        assertVisible(app.buttons["new_game"], in: app)
        record("Fixed-Home-Landscape", app: app)
        app.buttons["new_game"].tap()
        XCTAssertEqual(app.scrollViews.count, 0)
        assertVisible(app.buttons["start_game"], in: app)
        assertVariantsVisible(app)
        record("Fixed-Setup-Landscape", app: app)
    }
    @MainActor func testLargestTextKeepsBoardAndHomeAccessible() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-demo", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        assertFixedBoard(app)
        assertVisible(app.buttons["legal_moves"], in: app)
        record("Fixed-Game-Largest-Text", app: app)
        app.buttons["legal_moves"].tap()
        assertVisible(app.buttons["next_page"], in: app)
        app.buttons["next_page"].tap()
        XCTAssertTrue(app.staticTexts["page_count"].label.hasPrefix("2"))
        app.buttons["Fertig"].tap()
        app.navigationBars.buttons.firstMatch.tap()
        assertVisible(app.buttons["continue_game"], in: app)
        assertVisible(app.buttons["new_game"], in: app)
        assertVisible(app.buttons["learn_rules"], in: app)
        XCTAssertEqual(app.scrollViews.count, 0)
        record("Fixed-Home-Largest-Text", app: app)
        app.buttons["new_game"].tap()
        assertVisible(app.buttons["start_game"], in: app)
        assertVariantsVisible(app)
        record("Fixed-Setup-Largest-Text", app: app)
    }
    @MainActor func testLargestTextFitsLandscape() {
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-demo", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        assertFixedBoard(app)
        record("Fixed-Game-Largest-Landscape", app: app)
        app.navigationBars.buttons.firstMatch.tap()
        assertVisible(app.buttons["continue_game"], in: app)
        assertVisible(app.buttons["new_game"], in: app)
        assertVisible(app.buttons["learn_rules"], in: app)
        record("Fixed-Home-Largest-Landscape", app: app)
        app.buttons["new_game"].tap()
        assertVisible(app.buttons["start_game"], in: app)
        assertVariantsVisible(app)
        record("Fixed-Setup-Largest-Landscape", app: app)
    }
    @MainActor func testLicenseAndAboutFitLargestLandscapeText() {
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        app.buttons["about"].tap()
        scrollTo(app.buttons["license"], in: app.scrollViews["about_sections"])
        app.buttons["license"].tap()
        let document = app.textViews["license_document"]
        let fullText = document.value as? String ?? ""
        XCTAssertTrue(fullText.contains("GNU AFFERO"))
        XCTAssertTrue(fullText.contains("How to Apply These Terms"))
        XCTAssertGreaterThan(fullText.count, 30_000)
        XCTAssertFalse(app.buttons["next_page"].exists)
        assertVisible(document, in: app)
        document.swipeUp()
        record("Fixed-License-Largest-Landscape", app: app)
    }
    @MainActor func testRulesUsePagesWithoutScrolling() {
        let app = launch()
        app.buttons["learn_rules"].tap()
        let firstText = app.textViews.firstMatch.value as? String
        XCTAssertFalse(firstText?.isEmpty ?? true)
        app.buttons["next_page"].tap()
        XCTAssertNotEqual(app.textViews.firstMatch.value as? String, firstText)
        app.buttons["previous_page"].tap()
        XCTAssertEqual(app.textViews.firstMatch.value as? String, firstText)
        record("Paged-Rules", app: app)
    }

    @MainActor func testAppearanceDefaultsAndChangesPersistAcrossRelaunch() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-save", UUID().uuidString, "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        XCTAssertFalse(app.buttons["Darstellung"].exists)
        app.buttons["new_game"].tap()
        app.buttons["start_game"].tap()
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "value CONTAINS %@", "mögliches Ziel")).count, 0)
        app.buttons["node_a7"].tap()
        XCTAssertTrue(app.staticTexts["Du bist am Zug."].waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "value CONTAINS %@", "Ziel des letzten Zuges")).count, 0)
        let boardFrame = app.buttons["node_a7"].frame
        gameOptions(in: app).tap()
        record("Options-Game-Menu", app: app)
        XCTAssertEqual(app.buttons["Darstellung"].label, "Darstellung")
        XCTAssertEqual(app.buttons["Spielstärke"].label, "Spielstärke")
        app.buttons["Darstellung"].tap()
        XCTAssertTrue(app.navigationBars["Darstellung"].exists)
        record("Options-Appearance-Defaults", app: app)
        for key in ["show_legal", "show_last", "disable_stone_animations"] {
            XCTAssertEqual(app.switches[key].firstMatch.value as? String, "0")
            toggleSwitch(key, in: app)
        }
        app.buttons["display_done"].tap()
        XCTAssertEqual(app.buttons["node_a7"].frame, boardFrame)
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "value CONTAINS %@", "mögliches Ziel")).count, 22)
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "value CONTAINS %@", "Ziel des letzten Zuges")).count, 1)
        app.terminate()
        app.launch()
        app.buttons["continue_game"].tap()
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "value CONTAINS %@", "mögliches Ziel")).count, 22)
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "value CONTAINS %@", "Ziel des letzten Zuges")).count, 1)
        gameOptions(in: app).tap()
        app.buttons["Darstellung"].tap()
        for key in ["show_legal", "show_last", "disable_stone_animations"] {
            XCTAssertEqual(app.switches[key].firstMatch.value as? String, "1")
            toggleSwitch(key, in: app)
        }
        app.buttons["display_done"].tap()
        for fragment in ["mögliches Ziel", "Ziel des letzten Zuges"] {
            XCTAssertEqual(app.buttons.matching(NSPredicate(format: "value CONTAINS %@", fragment)).count, 0)
        }
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Computer:")).firstMatch.exists)
        record("Options-Clean-Board", app: app)
        app.buttons["hint"].tap()
        XCTAssertTrue(app.staticTexts["hint_suggestion"].waitForExistence(timeout: 8))
    }

    @MainActor private func showSetupPanel(_ key: String, in app: XCUIApplication) {
        if app.buttons["setup_tab_" + key].exists {
            app.buttons["setup_tab_" + key].tap()
        } else if ["advanced", "style", "book"].contains(key) && !app.buttons["algorithm_pvs"].exists {
            app.buttons["advanced_options"].tap()
        }
    }

    @MainActor func testAccentPalettesApplyAndPersist() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-save", UUID().uuidString, "-ui-appearance", "light",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        record("Palette-Slate-Home-Light", app: app)
        app.buttons["new_game"].tap()
        app.buttons["start_game"].tap()
        gameOptions(in: app).tap()
        app.buttons["Darstellung"].tap()
        XCTAssertTrue(app.buttons["accent_slate"].isSelected)
        XCTAssertLessThan(app.buttons["accent_slate"].frame.minX, app.buttons["accent_forest"].frame.minX)
        for name in ["slate", "forest", "aubergine", "terracotta", "petrol", "rose"] {
            let choice = app.buttons["accent_" + name]
            assertVisible(choice, in: app)
            choice.tap()
            XCTAssertTrue(choice.isSelected)
            XCTAssertEqual(app.scrollViews.count, 0)
            record("Palette-\(name)-Options-Light", app: app)
        }
        app.buttons["accent_rose"].tap()
        app.buttons["display_done"].tap()
        app.buttons["hint"].tap()
        XCTAssertTrue(app.staticTexts["hint_suggestion"].waitForExistence(timeout: 8))
        record("Palette-Rose-Game-Light", app: app)
        app.terminate()
        app.launch()
        record("Palette-Rose-Home-Restored", app: app)
        app.buttons["continue_game"].tap()
        gameOptions(in: app).tap()
        app.buttons["Darstellung"].tap()
        XCTAssertTrue(app.buttons["accent_rose"].isSelected)
        app.terminate()
        app.launchArguments = app.launchArguments.map { $0 == "light" ? "dark" : $0 }
        app.launch()
        record("Palette-Rose-Home-Dark", app: app)
        app.buttons["continue_game"].tap()
        gameOptions(in: app).tap()
        app.buttons["Darstellung"].tap()
        XCTAssertTrue(app.buttons["accent_rose"].isSelected)
        record("Palette-Rose-Options-Dark", app: app)
        app.buttons["accent_slate"].tap()
        record("Palette-Slate-Options-Dark", app: app)
    }
    @MainActor private func assertVariantsVisible(_ app: XCUIApplication) {
        showSetupPanel("variant", in: app)
        for key in ["classic", "twelve", "morabaraba", "lasker"] {
            assertVisible(app.buttons["variant_" + key], in: app)
            XCTAssertLessThanOrEqual(app.buttons["variant_" + key].frame.maxY, app.buttons["start_game"].frame.minY - 2, "Variant must not overlap the start button")
        }
    }
    @MainActor func testAdaptiveModePersistsWithoutOverwritingTheFixedLevel() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-save", UUID().uuidString, "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        app.buttons["new_game"].tap()
        let picker = app.segmentedControls["strength_mode"]
        let slider = app.sliders["difficulty_slider"]
        XCTAssertTrue(picker.buttons["Fest"].isSelected)
        slider.adjust(toNormalizedSliderPosition: 0.75)
        app.buttons["start_game"].tap()
        gameOptions(in: app).tap()
        app.buttons["Neue Partie"].tap()
        picker.buttons["Automatisch"].tap()
        XCTAssertFalse(slider.isEnabled)
        XCTAssertEqual(app.staticTexts["difficulty_value"].label, "1 · Sehr leicht")
        record("Adaptive-Difficulty", app: app)
        app.buttons["start_game"].tap()
        app.alerts.buttons["Ersetzen"].tap()
        app.terminate()
        app.launch()
        app.buttons["new_game"].tap()
        XCTAssertTrue(picker.buttons["Automatisch"].isSelected)
        picker.buttons["Fest"].tap()
        XCTAssertTrue(slider.isEnabled)
        XCTAssertEqual(app.staticTexts["difficulty_value"].label, "4 · Schwer")
        app.navigationBars.buttons["Abbrechen"].tap()
        app.buttons["continue_game"].tap()
        gameOptions(in: app).tap()
        app.buttons["Spielstärke"].tap()
        XCTAssertTrue(picker.buttons["Automatisch"].isSelected)
        picker.buttons["Fest"].tap()
        XCTAssertEqual(app.staticTexts["difficulty_value"].label, "4 · Schwer")
        app.buttons["computer_done"].tap()
        gameOptions(in: app).tap()
        app.buttons["Neue Partie"].tap()
        XCTAssertTrue(picker.buttons["Fest"].isSelected)
    }

    @MainActor func testDifficultyStartsAtOneAndRemembersConfirmedLevelAcrossGamesAndRelaunch() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-save", UUID().uuidString,
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        app.buttons["new_game"].tap()
        XCTAssertEqual(app.staticTexts["difficulty_value"].label, "1 · Sehr leicht")
        app.sliders["difficulty_slider"].adjust(toNormalizedSliderPosition: 0.75)
        app.buttons["start_game"].tap()
        XCTAssertTrue(gameOptions(in: app).waitForExistence(timeout: 5))

        gameOptions(in: app).tap()
        app.buttons["Neue Partie"].tap()
        XCTAssertEqual(app.staticTexts["difficulty_value"].label, "4 · Schwer")
        app.sliders["difficulty_slider"].adjust(toNormalizedSliderPosition: 0)
        app.buttons["start_game"].tap() // Replacement is only proposed, not confirmed.
        app.alerts.buttons["Abbrechen"].tap()
        app.navigationBars["Neue Partie"].buttons["Abbrechen"].tap()

        gameOptions(in: app).tap()
        app.buttons["Spielstärke"].tap()
        XCTAssertEqual(app.staticTexts["difficulty_value"].label, "4 · Schwer")
        app.sliders["difficulty_slider"].adjust(toNormalizedSliderPosition: 1)
        app.buttons["computer_done"].tap()
        gameOptions(in: app).tap()
        app.buttons["Spielstärke"].tap()
        XCTAssertEqual(app.staticTexts["difficulty_value"].label, "5 · Sehr schwer")
        app.sliders["difficulty_slider"].adjust(toNormalizedSliderPosition: 0)
        app.navigationBars.buttons["Abbrechen"].tap()

        app.terminate()
        app.launch()
        app.buttons["new_game"].tap()
        XCTAssertEqual(app.staticTexts["difficulty_value"].label, "5 · Sehr schwer")
        app.buttons["opponent_local"].tap()
        app.buttons["start_game"].tap()
        app.alerts.buttons["Ersetzen"].tap()
        XCTAssertTrue(gameOptions(in: app).waitForExistence(timeout: 5))
        gameOptions(in: app).tap()
        app.buttons["Neue Partie"].tap()
        XCTAssertEqual(app.staticTexts["difficulty_value"].label, "5 · Sehr schwer")
    }

    @MainActor func testAdvancedSearchSelectionAndExplanations() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-save", UUID().uuidString, "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        app.buttons["new_game"].tap()
        XCTAssertFalse(app.buttons["Spielstärke"].exists)
        XCTAssertFalse(app.buttons["algorithm_pvs"].exists)
        XCTAssertTrue(app.staticTexts["difficulty_value"].label.hasPrefix("1"))
        assertVariantsVisible(app)
        record("Inline-Setup", app: app)
        showSetupPanel("advanced", in: app)
        XCTAssertTrue(app.buttons["algorithm_mtdf"].isSelected)
        app.buttons["algorithm_pvs"].tap()
        app.buttons["effort_extended"].tap()
        showSetupPanel("style", in: app)
        XCTAssertTrue(app.buttons["style_balanced"].isSelected)
        app.buttons["style_blocking"].tap()
        app.buttons["info_style_help"].tap()
        var styleExplanation = ""
        for _ in 0..<12 {
            styleExplanation += (app.textViews.firstMatch.value as? String) ?? ""
            let next = app.buttons.matching(NSPredicate(format: "identifier == %@ AND enabled == true", "next_page")).firstMatch
            if !next.exists { break }
            next.tap()
        }
        for text in ["Voreinstellung", "Stärke:", "Schwäche:", "schwächer", "unabhängig von der Spielstufe"] {
            XCTAssertTrue(styleExplanation.contains(text))
        }
        app.navigationBars["Spielstil erklärt"].buttons["Fertig"].tap()
        showSetupPanel("book", in: app)
        XCTAssertTrue(app.buttons["book_automatic"].isSelected)
        app.buttons["book_off"].tap()
        app.buttons["info_book_help"].tap()
        var bookExplanation = ""
        for _ in 0..<12 {
            bookExplanation += (app.textViews.firstMatch.value as? String) ?? ""
            let next = app.buttons.matching(NSPredicate(format: "identifier == %@ AND enabled == true", "next_page")).firstMatch
            if !next.exists { break }
            next.tap()
        }
        for text in ["Stufe 4 und 5", "offline", "keinen perfekten", "Spielstil"] {
            XCTAssertTrue(bookExplanation.contains(text))
        }
        app.navigationBars["Eröffnungsbuch"].buttons["Fertig"].tap()
        showSetupPanel("advanced", in: app)
        XCTAssertTrue(app.navigationBars["Neue Partie"].exists)
        XCTAssertEqual(app.scrollViews.count, 0)
        record("Inline-Setup-Advanced", app: app)
        app.buttons["info_search_comparison"].tap()
        var explanation = ""
        for _ in 0..<12 {
            explanation += (app.textViews.firstMatch.value as? String) ?? ""
            let next = app.buttons.matching(NSPredicate(format: "identifier == %@ AND enabled == true", "next_page")).firstMatch
            if !next.exists { break }
            next.tap()
        }
        for fragment in ["MTD(f) · Voreinstellung", "PVS · Alternative", "Stärke:", "Schwäche:", "mittleren Stufe", "keinen belastbaren"] {
            XCTAssertTrue(explanation.contains(fragment))
        }
        app.navigationBars["Suchverfahren erklärt"].buttons["Fertig"].tap()
        app.buttons["start_game"].tap()
        gameOptions(in: app).tap()
        app.buttons["Spielstärke"].tap()
        showSetupPanel("advanced", in: app)
        XCTAssertTrue(app.buttons["algorithm_pvs"].isSelected)
        XCTAssertTrue(app.buttons["effort_extended"].isSelected)
        showSetupPanel("style", in: app)
        XCTAssertTrue(app.buttons["style_blocking"].isSelected)
        record("Inline-Computer-Options", app: app)
        app.buttons["computer_done"].tap()
        app.buttons["node_a7"].tap()
        XCTAssertTrue(app.staticTexts["Du bist am Zug."].waitForExistence(timeout: 10))
        app.terminate()
        app.launch()
        app.buttons["continue_game"].tap()
        gameOptions(in: app).tap()
        app.buttons["Spielstärke"].tap()
        showSetupPanel("style", in: app)
        XCTAssertTrue(app.buttons["style_blocking"].isSelected)
        app.buttons["style_balanced"].tap()
        showSetupPanel("book", in: app)
        XCTAssertTrue(app.buttons["book_off"].isSelected)
        app.buttons["book_automatic"].tap()
        app.buttons["computer_done"].tap()
        gameOptions(in: app).tap()
        app.buttons["Spielstärke"].tap()
        showSetupPanel("style", in: app)
        XCTAssertTrue(app.buttons["style_balanced"].isSelected)
        showSetupPanel("book", in: app)
        XCTAssertTrue(app.buttons["book_automatic"].isSelected)
    }

    @MainActor func testFiveLevelsAndCancelledAdvancedChanges() {
        let app = launch()
        app.buttons["new_game"].tap()
        for level in 1...5 {
            app.sliders["difficulty_slider"].adjust(toNormalizedSliderPosition: CGFloat(level - 1) / 4)
            XCTAssertTrue(app.staticTexts["difficulty_value"].label.hasPrefix("\(level) ·"))
        }
        for key in ["twelve", "morabaraba", "lasker", "classic"] {
            app.buttons["variant_" + key].tap()
            XCTAssertTrue(app.buttons["variant_" + key].isSelected)
        }
        app.buttons["opponent_local"].tap()
        XCTAssertFalse(app.sliders["difficulty_slider"].isEnabled)
        XCTAssertFalse(app.segmentedControls["strength_mode"].buttons["Automatisch"].isEnabled)
        XCTAssertFalse(app.buttons["advanced_options"].isEnabled)
        app.buttons["opponent_computer"].tap()
        XCTAssertTrue(app.staticTexts["difficulty_value"].label.hasPrefix("5"))
        app.buttons["start_game"].tap()
        XCTAssertFalse(app.otherElements["player_1"].label.contains("Stufe"))
        gameOptions(in: app).tap()
        app.buttons["Spielstärke"].tap()
        showSetupPanel("advanced", in: app)
        app.buttons["algorithm_pvs"].tap()
        app.buttons["effort_extended"].tap()
        showSetupPanel("style", in: app)
        app.buttons["style_blocking"].tap()
        showSetupPanel("book", in: app)
        app.buttons["book_off"].tap()
        app.navigationBars["Spielstärke"].buttons["Abbrechen"].tap()
        gameOptions(in: app).tap()
        app.buttons["Spielstärke"].tap()
        showSetupPanel("advanced", in: app)
        XCTAssertTrue(app.buttons["algorithm_mtdf"].isSelected)
        XCTAssertTrue(app.buttons["effort_standard"].isSelected)
        showSetupPanel("style", in: app)
        XCTAssertTrue(app.buttons["style_balanced"].isSelected)
        showSetupPanel("book", in: app)
        XCTAssertTrue(app.buttons["book_automatic"].isSelected)
        app.buttons["computer_done"].tap()
        app.buttons["node_a7"].tap()
        XCTAssertTrue(app.staticTexts["Du bist am Zug."].waitForExistence(timeout: 10))
    }

    @MainActor func testOptionsFitLargestTextInLandscapeWithoutScrolling() {
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-demo", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        gameOptions(in: app).tap()
        app.buttons["Darstellung"].tap()
        for key in ["show_legal", "show_last", "disable_stone_animations"] {
            let toggle = app.switches[key].firstMatch
            if !toggle.exists { app.buttons["next_page"].tap() }
            assertVisible(toggle, in: app)
            toggleSwitch(key, in: app)
            XCTAssertEqual(app.scrollViews.count, 0)
        }
        record("Inline-Appearance-Largest-Landscape", app: app)
        for name in ["slate", "forest", "aubergine", "terracotta", "petrol", "rose"] {
            let choice = app.buttons["accent_" + name]
            for _ in 0..<8 {
                if choice.exists { break }
                app.buttons["next_page"].tap()
            }
            assertVisible(choice, in: app)
            choice.tap()
            XCTAssertTrue(choice.isSelected)
            XCTAssertEqual(app.scrollViews.count, 0)
        }
        record("Palette-Largest-Landscape", app: app)
        app.buttons["display_done"].tap()
        gameOptions(in: app).tap()
        app.buttons["Neue Partie"].tap()
        showSetupPanel("difficulty", in: app)
        assertVisible(app.sliders["difficulty_slider"], in: app)
        assertVisible(app.buttons["info_computer_help"], in: app)
        record("Inline-Difficulty-Largest-Landscape", app: app)
        assertVariantsVisible(app)
        for key in ["classic", "twelve", "morabaraba", "lasker"] {
            app.buttons["variant_" + key].tap()
            XCTAssertTrue(app.buttons["variant_" + key].isSelected)
            XCTAssertTrue(app.navigationBars["Neue Partie"].exists)
        }
        record("Inline-Variants-Largest-Landscape", app: app)
        showSetupPanel("advanced", in: app)
        for key in ["algorithm_mtdf", "algorithm_pvs", "effort_standard", "effort_extended", "info_search_comparison", "info_search_help"] {
            assertVisible(app.buttons[key], in: app)
            XCTAssertLessThanOrEqual(app.buttons[key].frame.maxY, app.buttons["start_game"].frame.minY - 2)
        }
        XCTAssertEqual(app.scrollViews.count, 0)
        assertVisible(app.buttons["start_game"], in: app)
        record("Inline-Advanced-Largest-Landscape", app: app)
        showSetupPanel("style", in: app)
        for key in ["style_balanced", "style_blocking", "info_style_help"] {
            assertVisible(app.buttons[key], in: app)
            XCTAssertLessThanOrEqual(app.buttons[key].frame.maxY, app.buttons["start_game"].frame.minY - 2)
        }
        app.buttons["style_blocking"].tap()
        XCTAssertTrue(app.buttons["style_blocking"].isSelected)
        XCTAssertEqual(app.scrollViews.count, 0)
        record("Inline-Style-Largest-Landscape", app: app)
        showSetupPanel("book", in: app)
        for key in ["book_automatic", "book_off", "info_book_help"] {
            assertVisible(app.buttons[key], in: app)
            XCTAssertLessThanOrEqual(app.buttons[key].frame.maxY, app.buttons["start_game"].frame.minY - 2)
        }
        app.buttons["book_off"].tap()
        XCTAssertTrue(app.buttons["book_off"].isSelected)
        XCTAssertEqual(app.scrollViews.count, 0)
        record("Inline-Book-Largest-Landscape", app: app)
        app.buttons["start_game"].tap()
        assertVisible(app.alerts.buttons["Ersetzen"], in: app)
        record("Replace-Game-Inline-Largest-Landscape", app: app)
    }
}
