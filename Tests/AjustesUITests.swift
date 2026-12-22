import XCTest

/// Percorre a aba Ajustes como uma pessoa faria e confere o efeito na aba Monitor.
@MainActor
final class AjustesUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testAjustesMudamOMonitor() {
        app.launch()
        XCTAssertTrue(row("Disco").waitForExistence(timeout: 15))
        XCTAssertLessThan(row("CPU").frame.minY, row("Memória").frame.minY)
        sleep(3)
        photo("1-monitor")

        open("Ajustes")
        XCTAssertFalse(app.staticTexts["O widget não recebe estes ajustes"].exists)
        photo("2-ajustes-medio")
        app.buttons["Pequeno"].tap()
        photo("3-ajustes-pequeno")
        app.buttons["Grande"].tap()
        photo("4-ajustes-grande")
        app.buttons["Médio"].tap()

        app.buttons["Escuro"].tap()
        app.buttons["Rosa"].tap()
        photo("5-tema-escuro-rosa")

        app.swipeUp()
        flip("Disco")
        let cpu = app.switches["CPU"], memory = app.switches["Memória"]
        grab(cpu).press(forDuration: 1.2, thenDragTo: grab(memory, dy: 0.95))
        sleep(1)
        photo("6-conteudo")
        XCTAssertGreaterThan(cpu.frame.minY, memory.frame.minY, "arrastar deve mudar a ordem")

        app.swipeUp()
        app.buttons["Avançado"].tap()
        XCTAssertTrue(app.staticTexts["Limites de aviso"].waitForExistence(timeout: 5))
        photo("7-avancado")

        checkMonitor("8-monitor-ajustado")

        // Os ajustes continuam depois de fechar o app.
        app.terminate()
        app.launch()
        checkMonitor("9-monitor-reaberto")

        open("Ajustes")
        app.swipeUp()
        app.swipeUp()
        app.buttons["Avançado"].tap()
        app.swipeUp()
        app.buttons["Restaurar ajustes padrão"].tap()
        app.buttons["Restaurar"].tap()
        open("Monitor")
        XCTAssertTrue(row("Disco").waitForExistence(timeout: 5))
        XCTAssertLessThan(row("CPU").frame.minY, row("Memória").frame.minY)
        photo("10-padrao")
    }

    private func checkMonitor(_ name: String) {
        open("Monitor")
        XCTAssertTrue(row("Memória").waitForExistence(timeout: 10))
        XCTAssertFalse(row("Disco").exists)
        XCTAssertLessThan(row("Memória").frame.minY, row("CPU").frame.minY)
        sleep(3)
        photo(name)
    }

    private func open(_ tab: String) {
        app.tabBars.buttons[tab].tap()
    }

    /// Uma linha da aba Monitor, lida como "CPU, 23%".
    private func row(_ name: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", name + ","))
            .firstMatch
    }

    private func flip(_ name: String) {
        app.switches[name].coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
    }

    private func grab(_ element: XCUIElement, dy: CGFloat = 0.5) -> XCUICoordinate {
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: dy))
    }

    private func photo(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
