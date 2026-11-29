import AppKit
import RemOutCore
import Testing
@testable import RemOut

/// Регрессия: AppModel создаётся в `App.init()`, когда `NSApp` ещё nil. Обращение к `NSApp`
/// там роняло боевой бинарник при запуске (UI-тесты этого не видели: они гоняют подмены).
@MainActor
@Suite("WorkspaceIconApplier")
struct WorkspaceIconApplierTests {

    @Test func settingDockIconWorksBeforeTheApplicationIsRunning() {
        let applier = WorkspaceIconApplier()

        applier.setDockIcon(.a2)   // раньше: падение «Unexpectedly found nil» на NSApp

        #expect(NSApplication.shared.applicationIconImage != nil)
    }

    @Test func finderIconIsLeftAloneWhenNotRunningFromAppBundle() {
        // Запуск не из .app (swift test, swift run): файлы не трогаем и сообщаем об успехе.
        let applier = WorkspaceIconApplier()

        #expect(applier.setFinderIcon(.reset))
        #expect(applier.setFinderIcon(.apply(.a3)))
    }
}
