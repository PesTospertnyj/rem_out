import Observation

/// The bundled icon (`AppIconID.bundledDefault`) means a pristine bundle, so selecting it removes any
/// custom Dock and Finder icon and restores a valid signature; any other icon is applied on top.
@MainActor
@Observable
public final class AppearanceModel {
    public private(set) var menuIconID: MenuIconID
    public private(set) var appIconID: AppIconID
    public private(set) var finderIconFailed = false

    @ObservationIgnored private let store: AppearanceStore
    @ObservationIgnored private let applier: IconApplier

    public init(store: AppearanceStore, applier: IconApplier) {
        self.store = store
        self.applier = applier
        menuIconID = store.menuIconID.flatMap(MenuIconID.init(rawValue:)) ?? .default
        appIconID = store.appIconID.flatMap(AppIconID.init(rawValue:)) ?? .bundledDefault
    }

    public func selectMenuIcon(_ id: MenuIconID) {
        menuIconID = id
        store.menuIconID = id.rawValue
    }

    public func selectAppIcon(_ id: AppIconID) {
        appIconID = id
        store.appIconID = id.rawValue
        applyAppIcon()
    }

    public func resetAppIcon() {
        selectAppIcon(.bundledDefault)
    }

    /// Called at launch: a rebuild resets the bundle icon, so the saved choice is applied again.
    public func reconcile() {
        applyAppIcon()
    }

    private func applyAppIcon() {
        let action: AppIconAction =
            appIconID == .bundledDefault ? .reset : .apply(appIconID)
        applier.setDockIcon(action)
        // A Finder failure is reported but does not roll back the selection.
        finderIconFailed = !applier.setFinderIcon(action)
    }
}
