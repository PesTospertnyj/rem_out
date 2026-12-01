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

    @Test func defaultsWhenStoreEmpty() {
        let model = makeModel()

        #expect(model.menuIconID == .m1)
        #expect(model.appIconID == .auto)
        #expect(!model.finderIconFailed)
    }

    @Test func restoresValidStoredSelection() {
        let s = AppearanceModelTests(menu: "M4", app: "A7")
        let model = s.makeModel()

        #expect(model.menuIconID == .m4)
        #expect(model.appIconID == .a7)
    }

    @Test func unknownStoredIDFallsBackToDefault() {
        // A1 and M3 were in the design review but not approved.
        let s = AppearanceModelTests(menu: "M3", app: "A1")
        let model = s.makeModel()

        #expect(model.menuIconID == .m1)
        #expect(model.appIconID == .auto)
    }

    @Test func retiredA10FallsBackToDefault() {
        let s = AppearanceModelTests(app: "A10")

        #expect(s.makeModel().appIconID == .auto)
    }

    @Test func selectingMenuIconPersistsAndLeavesAppIconAlone() {
        let model = makeModel()

        model.selectMenuIcon(.m2)

        #expect(model.menuIconID == .m2)
        #expect(store.menuIconID == "M2")
        #expect(applier.dockCalls.isEmpty)
        #expect(applier.finderCalls.isEmpty)
    }

    @Test func selectingOtherIconAppliesDockAndFinder() {
        let model = makeModel()

        model.selectAppIcon(.a3)

        #expect(model.appIconID == .a3)
        #expect(store.appIconID == "A3")
        #expect(applier.dockCalls == [.apply(.a3)])
        #expect(applier.finderCalls == [.apply(.a3)])
    }

    @Test func selectingAutoResetsDockAndFinderSoTheSystemFollowsTheTheme() {
        let model = makeModel()
        model.selectAppIcon(.a3)

        model.selectAppIcon(.auto)

        #expect(model.appIconID == .auto)
        #expect(applier.dockCalls.last == .reset)
        #expect(applier.finderCalls.last == .reset)
    }

    @Test func selectingA2IsAnOrdinaryCustomIcon() {
        let model = makeModel()

        model.selectAppIcon(.a2)

        #expect(applier.dockCalls == [.apply(.a2)])
        #expect(applier.finderCalls == [.apply(.a2)])
    }

    @Test func finderFailureKeepsSelectionAndExposesError() {
        let model = makeModel()
        applier.finderSucceeds = false

        model.selectAppIcon(.a3)

        #expect(model.appIconID == .a3)
        #expect(store.appIconID == "A3")
        #expect(applier.dockCalls == [.apply(.a3)])
        #expect(model.finderIconFailed)

        applier.finderSucceeds = true
        model.selectAppIcon(.a7)

        #expect(!model.finderIconFailed)
    }

    @Test func launchReappliesNonDefaultIcon() {
        let s = AppearanceModelTests(app: "A3")
        let model = s.makeModel()

        model.reconcile()

        #expect(s.applier.dockCalls == [.apply(.a3)])
        #expect(s.applier.finderCalls == [.apply(.a3)])
    }

    @Test func launchWithAutoResetsDockAndFinderIcon() {
        // A rebuild or manual edit may leave a stray custom icon on the bundle.
        let model = makeModel()

        model.reconcile()

        #expect(applier.dockCalls == [.reset])
        #expect(applier.finderCalls == [.reset])
    }

    @Test func resetToDefaultSelectsAutoAndResets() {
        let model = makeModel()
        model.selectAppIcon(.a3)

        model.resetAppIcon()

        #expect(model.appIconID == .auto)
        #expect(store.appIconID == "Auto")
        #expect(applier.dockCalls.last == .reset)
        #expect(applier.finderCalls.last == .reset)
    }
}
