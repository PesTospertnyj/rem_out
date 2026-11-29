import Observation

/// The baked icon (`AppIconID.bundledDefault`) means a pristine bundle, so selecting it removes any
/// custom Finder icon and restores a valid signature; any other icon is applied on top.
@MainActor
@Observable
public final class AppearanceModel {
    public private(set) var menuIconID: MenuIconID
    public private(set) var appIconID: AppIconID
    public private(set) var lastIconError: String?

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
        applier.setDockIcon(appIconID)
        let action: FinderIconAction =
            appIconID == .bundledDefault ? .reset : .apply(appIconID)
        // A Finder failure is reported but does not roll back the selection.
        lastIconError = applier.setFinderIcon(action)
            ? nil
            : "Иконка в Finder не изменена: нет доступа к приложению."
    }
}
