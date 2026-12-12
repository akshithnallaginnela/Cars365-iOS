import XCTest

final class CustomerNavigationTests: XCTestCase {
    func testPublicNavigationAndAccountEntryPoints() {
        let app = XCUIApplication()
        app.launchArguments = ["-app.language", "en"]
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 20))
        capture(app, "Home")
        app.tabBars.buttons["Buy Cars"].tap()
        XCTAssertTrue(app.navigationBars["Buy Cars"].exists)
        capture(app, "Buy Cars")
        app.tabBars.buttons["Sell"].tap()
        XCTAssertTrue(app.buttons["Sign in"].waitForExistence(timeout: 10))
        app.buttons["Sign in"].tap()
        XCTAssertTrue(app.textFields["10-digit mobile number"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Send code"].isEnabled)
        capture(app, "Sign in")
        app.buttons["Close"].tap()
        app.tabBars.buttons["Loans"].tap()
        XCTAssertTrue(app.navigationBars["Loans"].exists)
        capture(app, "Loans")
        app.tabBars.buttons["Profile"].tap()
        app.buttons["FAQ and support"].tap()
        XCTAssertTrue(app.staticTexts["Buying a car"].waitForExistence(timeout: 10))
        capture(app, "FAQ")
    }

    private func capture(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
