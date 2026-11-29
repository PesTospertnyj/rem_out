import Observation

/// Выбор значка в строке меню и иконки приложения.
///
/// Политика иконки в Finder: вшитая иконка (`AppIconID.bundledDefault`) означает
/// чистый бандл, поэтому для неё кастомная иконка снимается (`.reset`), и подпись
/// остаётся валидной. Любая другая накладывается поверх (`.apply`).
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
        // Неизвестный или устаревший ID (не одобренный в дизайне) даёт значение по умолчанию.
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

    /// Кнопка «Вернуть иконку по умолчанию».
    public func resetAppIcon() {
        selectAppIcon(.bundledDefault)
    }

    /// Вызывается при запуске: приводит Dock и Finder в соответствие с сохранённым выбором
    /// (после пересборки бандл мог потерять кастомную иконку или сохранить лишнюю).
    public func reconcile() {
        applyAppIcon()
    }

    private func applyAppIcon() {
        applier.setDockIcon(appIconID)
        let action: FinderIconAction =
            appIconID == .bundledDefault ? .reset : .apply(appIconID)
        // Dock и окно уже обновлены; сбой Finder только сообщаем, выбор не откатываем.
        lastIconError = applier.setFinderIcon(action)
            ? nil
            : "Иконка в Finder не изменена: нет доступа к приложению."
    }
}
