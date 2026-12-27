// iPad につないだキーボードでの操作。撮影用の固定の盤面（B × 7 を「4」まで入力、185 点）で確かめる。

import UIKit
import XCTest

@MainActor
final class KeyboardTests: XCTestCase {
    func testKeysEnterDeleteAndSubmitAnAnswer() throws {
        let app = try launchGame()
        let input = app.staticTexts["answerInput"]
        XCTAssertTrue(input.waitForExistence(timeout: 10))
        XCTAssertEqual(input.label, "4")

        app.typeKey(.delete, modifierFlags: [])
        expect(input, label: "--", "Delete で 1 文字消えるはず")

        app.typeKey("4", modifierFlags: [])
        app.typeKey("d", modifierFlags: [])
        expect(input, label: "4D", "0〜9 と A〜F で入力できるはず")

        app.typeKey(.return, modifierFlags: [])
        expect(input, label: "--", "Return で答えが確定するはず")
        XCTAssertTrue(app.staticTexts["195"].exists, "正解の 10 点が入るはず")
    }

    func testKeysDoNothingAfterTheGameEnds() throws {
        let app = try launchGame(extraArguments: ["-uitest-screenshot-result"])
        let score = app.staticTexts["resultScore"]
        XCTAssertTrue(score.waitForExistence(timeout: 10))
        let before = score.label
        let input = app.staticTexts["answerInput"]
        let inputBefore = input.label

        app.typeKey("4", modifierFlags: [])
        app.typeKey(.return, modifierFlags: [])
        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual(score.label, before, "時間切れのあとは点数が動かないはず")
        XCTAssertEqual(input.label, inputBefore, "時間切れのあとは入力も受け付けないはず")
    }

    private func launchGame(extraArguments: [String] = []) throws -> XCUIApplication {
        continueAfterFailure = false
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad のキーボードの確認")
        let app = XCUIApplication()
        app.launchArguments = ["-uitest-screenshot-fixture"] + extraArguments
        app.launch()
        let start = app.buttons["timeAttackButton"]
        XCTAssertTrue(start.waitForExistence(timeout: 30))
        start.tap()
        return app
    }

    private func expect(_ element: XCUIElement, label: String, _ message: String) {
        let matches = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label == %@", label), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [matches], timeout: 5), .completed, message)
    }
}
