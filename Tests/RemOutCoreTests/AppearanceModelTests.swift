import Testing
@testable import RemOutCore

@MainActor
@Suite("AppearanceModel")
struct AppearanceModelTests {
    let store: InMemoryAppearanceStore
    let applier = RecordingIconApplier()

    init(menu: String? = nil, app: String? = nil) {
        store = InMemoryAppearanceStore(menuIconID: menu, appIconID: app)
    }

    private func makeModel() -> AppearanceModel {
        AppearanceModel(store: store, applier: applier)
    }

    // MARK: Начальное состояние

    @Test func defaultsWhenStoreEmpty() {
        let model = makeModel()

        #expect(model.menuIconID == .m1)
        #expect(model.appIconID == .a2)
        #expect(model.lastIconError == nil)
    }

    @Test func restoresValidStoredSelection() {
        let s = AppearanceModelTests(menu: "M4", app: "A7")
        let model = s.makeModel()

        #expect(model.menuIconID == .m4)
        #expect(model.appIconID == .a7)
    }

    @Test func unknownStoredIDFallsBackToDefault() {
        // A1 и M3 были в макете, но не одобрены и в код не попали.
        let s = AppearanceModelTests(menu: "M3", app: "A1")
        let model = s.makeModel()

        #expect(model.menuIconID == .m1)
        #expect(model.appIconID == .a2)
    }

    // MARK: Значок меню

    @Test func selectingMenuIconPersistsAndLeavesAppIconAlone() {
        let model = makeModel()

        model.selectMenuIcon(.m2)

        #expect(model.menuIconID == .m2)
        #expect(store.menuIconID == "M2")
        #expect(applier.dockCalls.isEmpty)
        #expect(applier.finderCalls.isEmpty)
    }

    // MARK: Иконка приложения: политика Finder

    @Test func selectingOtherIconAppliesDockAndFinder() {
        let model = makeModel()

        model.selectAppIcon(.a3)

        #expect(model.appIconID == .a3)
        #expect(store.appIconID == "A3")
        #expect(applier.dockCalls == [.a3])
        #expect(applier.finderCalls == [.apply(.a3)])
    }

    @Test func selectingBundledIconResetsFinderIcon() {
        let model = makeModel()
        model.selectAppIcon(.a3)

        model.selectAppIcon(.a2)

        #expect(model.appIconID == .a2)
        #expect(applier.dockCalls.last == .a2)
        #expect(applier.finderCalls.last == .reset)
    }

    @Test func finderFailureKeepsSelectionAndExposesError() {
        let model = makeModel()
        applier.finderSucceeds = false

        model.selectAppIcon(.a3)

        #expect(model.appIconID == .a3)
        #expect(store.appIconID == "A3")
        #expect(applier.dockCalls == [.a3])
        #expect(model.lastIconError != nil)

        applier.finderSucceeds = true
        model.selectAppIcon(.a7)

        #expect(model.lastIconError == nil)
    }

    // MARK: Запуск

    @Test func launchReappliesNonDefaultIcon() {
        let s = AppearanceModelTests(app: "A3")
        let model = s.makeModel()

        model.reconcile()

        #expect(s.applier.dockCalls == [.a3])
        #expect(s.applier.finderCalls == [.apply(.a3)])
    }

    @Test func launchWithBundledIconResetsFinderIcon() {
        // После пересборки или ручной правки бандл мог остаться с лишней иконкой.
        let model = makeModel()

        model.reconcile()

        #expect(applier.dockCalls == [.a2])
        #expect(applier.finderCalls == [.reset])
    }

    // MARK: Кнопка «Вернуть иконку по умолчанию»

    @Test func resetToDefaultSelectsBundledAndResets() {
        let model = makeModel()
        model.selectAppIcon(.a3)

        model.resetAppIcon()

        #expect(model.appIconID == .a2)
        #expect(store.appIconID == "A2")
        #expect(applier.finderCalls.last == .reset)
    }
}
