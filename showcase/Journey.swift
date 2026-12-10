import XCTest

final class Journey: XCTestCase {
    let app = XCUIApplication()
    let title = "Защита проекта"
    lazy var folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("showcase", isDirectory: true)

    func mark(_ name: String) throws {
        let time = String(Date().timeIntervalSince1970)
        try time.write(to: folder.appendingPathComponent(name + ".time"), atomically: true, encoding: .utf8)
    }

    func take(_ name: String) throws {
        Thread.sleep(forTimeInterval: 0.6)
        try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appendingPathComponent(name + ".png"))
    }

    func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        if !element.waitForExistence(timeout: 6) {
            print(app.debugDescription)
            XCTFail("Missing \(element)", file: file, line: line)
            return
        }
        element.tap()
    }

    func row(_ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[cd] %@", name)).firstMatch
    }

    func tab(_ name: String) { tap(app.tabBars.buttons[name]) }

    func openTaskActions() {
        let item = app.navigationBars["Детали задания"].buttons["task-actions"]
        XCTAssertTrue(item.waitForExistence(timeout: 5))
        // Menu is visible in the navigation bar. Tapping its screen coordinate
        // avoids XCTest trying to scroll the fixed toolbar as a list element.
        let center = item.frame
        app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: center.midX - app.frame.minX,
                                 dy: center.midY - app.frame.minY)).tap()
    }

    func menuItem(_ label: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    func testStudentJourney() throws {
        continueAfterFailure = false
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        app.launchArguments = ["-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"]
        app.launch()
        XCTAssertTrue(app.staticTexts["0%"].waitForExistence(timeout: 10))
        try mark("01-home")
        try take("dashboard")
        Thread.sleep(forTimeInterval: 1.8)
        tap(row("Лабораторная работа"))
        XCTAssertTrue(app.navigationBars["Детали задания"].exists)
        try take("deadline")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        try mark("02-create")
        tap(app.buttons["Добавить задание"].firstMatch)
        let menu = app.buttons["Выбрать существующий предмет"]
        menu.coordinate(withNormalizedOffset: CGVector(dx: 0.23, dy: 0.5)).tap()
        let option = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Программирование")).firstMatch
        if option.waitForExistence(timeout: 2) {
            option.tap()
        } else {
            tap(app.textFields["Предмет"])
            app.typeText("Программирование\n")
        }
        tap(app.buttons["Высокий"].firstMatch)
        tap(app.buttons["Завтра"])
        tap(app.textFields["Название задания"])
        app.typeText(title + "\n")
        let save = app.buttons["Сохранить задание"]
        if !save.isHittable { app.swipeUp() }
        try take("create")
        tap(save)
        try mark("03-list")
        tab("Задания")
        XCTAssertTrue(row(title).exists)
        try take("tasks")
        let toggle = app.switches.matching(NSPredicate(format: "label CONTAINS %@", "высокий приоритет")).firstMatch
        XCTAssertTrue(toggle.exists)
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        if toggle.value as? String != "1" {
            let nativeSwitch = toggle.switches.firstMatch
            if nativeSwitch.exists { nativeSwitch.tap() }
        }
        XCTAssertTrue(row(title).exists)
        XCTAssertFalse(row("Повторить материал").exists)
        var search = app.searchFields.firstMatch
        if !search.isHittable { app.swipeDown(); search = app.searchFields.firstMatch }
        tap(search)
        search.typeText("Защита")
        XCTAssertTrue(row(title).exists)
        try take("search")
        tap(row(title))
        XCTAssertTrue(app.staticTexts["Высокий приоритет"].exists)
        try take("detail")
        try mark("04-calendar")
        tab("Календарь")
        let upcoming = app.buttons["upcoming-" + title]
        if !upcoming.isHittable { app.swipeUp() }
        tap(upcoming)
        app.swipeDown()
        try take("calendar")
        Thread.sleep(forTimeInterval: 1.2)
        let selected = app.buttons["day-" + title]
        if !selected.isHittable { app.swipeUp() }
        tap(selected)
        try mark("05-progress")
        tap(app.buttons["Отметить выполненным"])
        XCTAssertTrue(app.staticTexts["Задание выполнено"].exists)
        try take("completed")
        tab("Главная")
        XCTAssertTrue(app.staticTexts["25%"].exists)
        try take("progress")
        Thread.sleep(forTimeInterval: 2)
        try mark("06-end")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["25%"].waitForExistence(timeout: 6))
        tab("Предметы")
        try take("subjects")
        tap(row("Программирование"))
        tap(row(title))
        openTaskActions()
        tap(menuItem("Редактировать"))
        tap(app.buttons["Низкий"].firstMatch)
        try take("edit")
        let editSave = app.buttons["Сохранить задание"]
        if !editSave.isHittable { app.swipeUp() }
        tap(editSave)
        XCTAssertTrue(app.staticTexts["Низкий приоритет"].waitForExistence(timeout: 5))
        openTaskActions()
        tap(menuItem("Удалить"))
        try take("confirm-delete")
        let confirmation = app.sheets.buttons["Удалить"].firstMatch
        if confirmation.exists { tap(confirmation) } else { tap(app.buttons["Удалить"].firstMatch) }
        XCTAssertFalse(row(title).exists)
        tab("Главная")
        XCTAssertTrue(app.staticTexts["0%"].waitForExistence(timeout: 6))
    }
}
