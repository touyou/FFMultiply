// ハイスコアのリザルトで名前をたずねる画面と、広告の順番。広告は代わりの画面で確かめる。

import XCTest

@MainActor
final class NamePromptTests: XCTestCase {
    func testNamePromptComesBeforeTheAd() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-uitest-screenshot-fixture", "-uitest-screenshot-result", "-uitest-name-prompt"]
        app.launch()
        let start = app.buttons["timeAttackButton"]
        XCTAssertTrue(start.waitForExistence(timeout: 30))
        start.tap()

        let name = app.alerts.textFields.firstMatch
        let ad = app.staticTexts["placeholderAd"]
        XCTAssertTrue(name.waitForExistence(timeout: 10), "名前をたずねる画面が出るはず")
        XCTAssertFalse(ad.exists, "名前をたずねている間は広告を出さないはず")

        name.tap()
        name.typeText("Dad4")
        name.typeText(XCUIKeyboardKey.delete.rawValue)
        XCTAssertEqual(name.value as? String, "Dad", "ゲームのキーと重なる文字も、名前に入力できるはず")

        let cancel = app.alerts.buttons.matching(NSPredicate(format: "label IN %@", ["Cancel", "キャンセル"])).firstMatch
        cancel.tap()
        XCTAssertTrue(ad.waitForExistence(timeout: 10), "名前をたずね終えてから広告が出るはず")
    }
}
