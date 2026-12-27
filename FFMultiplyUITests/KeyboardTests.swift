// iPad につないだキーボードでの操作。撮影用の固定の盤面（B × 7 を「4」まで入力）で確かめる。
// Return と Delete は `typeKey` がアプリに届かないので、ここでは見ない。

import UIKit
import XCTest

@MainActor
final class KeyboardTests: XCTestCase {
    func testDigitsAndLettersEnterAnAnswer() throws {
        let app = try launchGame()
        let input = app.staticTexts["answerInput"]
        let delete = app.buttons["deleteButton"]
        XCTAssertTrue(input.waitForExistence(timeout: 10))
        XCTAssertEqual(input.label, "4")

        delete.tap()
        app.typeKey("4", modifierFlags: [])
        expect(input, label: "4", "数字を入力できるはず")

        for letter in ["a", "b", "c", "d", "e", "f"] {
            for modifiers: XCUIElement.KeyModifierFlags in [[], .shift] {
                app.typeKey(letter, modifierFlags: modifiers)
                expect(input, label: "4" + letter.uppercased(), "\(letter) を入力できるはず（Shift: \(modifiers == .shift)）")
                delete.tap()
                expect(input, label: "4", "1 文字消えるはず")
            }
        }
    }

    func testKeysDoNothingAfterTheGameEnds() throws {
        let app = try launchGame(extraArguments: ["-uitest-screenshot-result"])
        XCTAssertTrue(app.staticTexts["resultScore"].waitForExistence(timeout: 10))
        let input = app.staticTexts["answerInput"]
        let inputBefore = input.label

        app.typeKey("4", modifierFlags: [])
        app.typeKey("d", modifierFlags: .shift)
        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual(input.label, inputBefore, "時間切れのあとは入力を受け付けないはず")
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
