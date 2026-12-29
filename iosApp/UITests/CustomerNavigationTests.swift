import XCTest

final class CustomerNavigationTests: XCTestCase {
    func testSankrantiLaunchSplash() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-app.language", "en", "--ui-public-capture", "--ui-splash-capture"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["festival.splash"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)["splash.greeting"].waitForExistence(timeout: 3))
        capture(app, "00-Sankranti-launch")
    }

    func testOTPAndRegistrationLayoutsWithoutSendingSMS() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-app.language", "en", "--ui-otp-capture"]
        app.launch()
        XCTAssertTrue(app.textFields["Verification code"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        let verify = app.buttons["auth.verify"]
        XCTAssertTrue(verify.waitForExistence(timeout: 5))
        XCTAssertLessThanOrEqual(verify.frame.maxY, app.keyboards.firstMatch.frame.minY + 1)
        XCTAssertFalse(verify.isEnabled)
        capture(app, "10-OTP-layout")
        app.terminate()
        app.launchArguments = ["--ui-testing", "-app.language", "en", "--ui-registration-capture"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Which brands do you prefer?"].waitForExistence(timeout: 20))
        capture(app, "11-Registration-layout")
        app.swipeUp()
        let submit = app.buttons["Continue"].firstMatch
        XCTAssertTrue(submit.isHittable)
        XCTAssertFalse(submit.isEnabled)
        capture(app, "11b-Registration-submit-reachable")
        app.swipeDown()
        let back = app.buttons["auth.registration.back"]
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        back.tap()
        XCTAssertTrue(app.staticTexts["Enter your mobile number"].waitForExistence(timeout: 10))
    }
    func testFirstLaunchMatchesAndroidSignInEntry() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-app.language", "en"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Enter your mobile number"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.textFields["10-digit mobile number"].exists)
        XCTAssertFalse(app.buttons["auth.send"].isEnabled)
        capture(app, "01-Android-matched-login")
    }

    func testCarDetailPreview() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-app.language", "en", "--ui-public-capture"]
        app.launch()
        XCTAssertTrue(tabButton(app, id: "tab.buy", label: "Buy Cars").waitForExistence(timeout: 20))
        tabButton(app, id: "tab.buy", label: "Buy Cars").tap()
        let car = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "inventory.car.")).firstMatch
        for _ in 0..<4 {
            if car.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(car.waitForExistence(timeout: 10))
        XCTAssertTrue(car.isHittable)
        car.tap()
        XCTAssertTrue(app.buttons["Share car"].waitForExistence(timeout: 10))
        capture(app, "03b-Car-detail")
    }

    func testPublicNavigationFiltersAndAccountEntryPoints() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-app.language", "en", "--ui-public-capture"]
        app.launch()
        XCTAssertTrue(tabButton(app, id: "tab.home", label: "Home").waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["Explore auction cars"].waitForExistence(timeout: 10))
        capture(app, "02-Home-with-glass-tabs")
        app.swipeUp()
        XCTAssertTrue(app.staticTexts["Instagram"].waitForExistence(timeout: 10))
        capture(app, "02b-Home-social-and-handovers")
        let handover = app.buttons["Customer vehicle handover 1"]
        if !handover.isHittable { app.swipeUp() }
        XCTAssertTrue(handover.waitForExistence(timeout: 10))
        handover.tap()
        XCTAssertTrue(app.buttons["Close"].waitForExistence(timeout: 10))
        capture(app, "02c-Customer-handover-gallery")
        app.buttons["Close"].tap()

        tabButton(app, id: "tab.buy", label: "Buy Cars").tap()
        XCTAssertTrue(tabButton(app, id: "tab.buy", label: "Buy Cars").isSelected)
        XCTAssertTrue(app.textFields["Search brand or model (e.g. Swift, Creta)"].waitForExistence(timeout: 10))
        capture(app, "03-Buy-Cars")
        app.buttons["inventory.filters"].tap()
        XCTAssertTrue(app.buttons["Apply filters"].waitForExistence(timeout: 10))
        capture(app, "04-Filter-sheet")
        app.buttons["Diesel"].tap()
        app.buttons["Apply filters"].tap()
        XCTAssertTrue(app.buttons["Clear all"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["inventory.filters"].label.contains("(1)"))
        app.buttons["Clear all"].tap()

        tabButton(app, id: "tab.sell", label: "Sell").tap()
        XCTAssertTrue(tabButton(app, id: "tab.sell", label: "Sell").isSelected)
        XCTAssertTrue(app.textFields["TS09 AB 1234"].waitForExistence(timeout: 10))
        capture(app, "05-Sell-landing")
        app.textFields["TS09 AB 1234"].tap()
        app.textFields["TS09 AB 1234"].typeText("TS09AB1234")
        app.buttons["Get my car valuation"].tap()
        XCTAssertTrue(app.buttons["Sign in"].waitForExistence(timeout: 10))
        app.buttons["Sign in"].tap()
        XCTAssertTrue(app.textFields["10-digit mobile number"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["auth.send"].isEnabled)
        capture(app, "06-Contextual-sign-in")
        app.buttons["Close"].tap()

        tabButton(app, id: "tab.loans", label: "Loans").tap()
        XCTAssertTrue(tabButton(app, id: "tab.loans", label: "Loans").isSelected)
        XCTAssertTrue(app.staticTexts["Car Loans"].waitForExistence(timeout: 10))
        capture(app, "07-Loans-landing")
        tabButton(app, id: "tab.profile", label: "Profile").tap()
        XCTAssertTrue(tabButton(app, id: "tab.profile", label: "Profile").isSelected)
        XCTAssertTrue(app.staticTexts["My Profile"].waitForExistence(timeout: 10))
        capture(app, "08-Profile")
        app.swipeUp()
        let faq = app.buttons["FAQ and support"]
        if !faq.isHittable { app.swipeUp() }
        XCTAssertTrue(faq.waitForExistence(timeout: 10))
        faq.tap()
        XCTAssertTrue(app.staticTexts["Buying a car"].waitForExistence(timeout: 10))
        capture(app, "09-FAQ")
    }

    private func tabButton(_ app: XCUIApplication, id: String, label: String) -> XCUIElement {
        let custom = app.buttons[id]
        if custom.exists { return custom }
        return app.tabBars.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", label)).firstMatch
    }

    private func capture(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
