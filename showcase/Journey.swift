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
        XCTAssertTrue(element.waitForExistence(timeout: 6), "Missing \(element)", file: file, line: line)
        element.tap()
    }

    func row(_ name: String) -> XCUIElement {
        app.buttons.containing(NSPredicate(format: "label CONTAINS[cd] %@", name)).firstMatch
    }

    func tab(_ name: String) { tap(app.tabBars.buttons[name]) }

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
        tap(app.textFields["Название задания"])
        app.typeText(title)
        tap(app.buttons["Выбрать существующий предмет"])
        tap(app.buttons["Программирование"].firstMatch)
        let priority = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "Приоритет")).firstMatch
        tap(priority)
        tap(app.buttons["Высокий"].firstMatch)
        let date = app.datePickers.firstMatch
        if !date.isHittable { app.swipeUp() }
        tap(date)
        // Use tomorrow, except on the month's last day when yesterday stays visible.
        let cal = Calendar.current
        let today = Date()
        let last = cal.range(of: .day, in: .month, for: today)!.count
        let offset = cal.component(.day, from: today) == last ? -1 : 1
        let targetDay = cal.date(byAdding: .day, value: offset, to: today)!
        let number = String(cal.component(.day, from: targetDay))
        let day = app.buttons.matching(NSPredicate(format: "label == %@ OR label BEGINSWITH %@ OR label CONTAINS %@", number, number + " ", " " + number + " ")).firstMatch
        tap(day)
        if day.exists && day.isHittable {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.06, dy: 0.14)).tap()
        }
        let save = app.buttons["Сохранить задание"]
        if !save.isHittable { app.swipeUp() }
        try take("create")
        tap(save)
        try mark("03-list")
        tab("Задания")
        XCTAssertTrue(row(title).exists)
        try take("tasks")
        let toggle = app.switches.containing(NSPredicate(format: "label CONTAINS %@", "высокий приоритет")).firstMatch
        tap(toggle)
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
        let upcoming = row(title)
        if !upcoming.isHittable { app.swipeUp() }
        tap(upcoming)
        app.swipeDown()
        try take("calendar")
        Thread.sleep(forTimeInterval: 1.2)
        let selected = row(title)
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
        let menu = app.navigationBars.buttons.allElementsBoundByIndex.last!
        tap(menu)
        tap(app.buttons["Редактировать"])
        tap(app.textFields["Название задания"])
        app.typeText(" — итог")
        let editSave = app.buttons["Сохранить задание"]
        if !editSave.isHittable { app.swipeUp() }
        tap(editSave)
        XCTAssertTrue(app.staticTexts[title + " — итог"].exists)
        tap(menu)
        tap(app.buttons["Удалить"])
        tap(app.buttons["Удалить"])
        XCTAssertFalse(row(title).exists)
    }
}
