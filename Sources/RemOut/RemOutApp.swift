import AppKit
import RemOutCore
import SwiftUI

/// Собирает граф зависимостей и запускает наблюдение за системой.
@MainActor
final class AppModel {
    static let shared = AppModel()

    let engine: LayoutEngine
    let login: LoginItemModel
    private let bridge: SystemEventBridge

    private init() {
        engine = LayoutEngine(
            sources: TISInputSources(),
            runningApps: WorkspaceRunningApps(),
            store: UserDefaultsStore(),
            ownBundleID: Bundle.main.bundleIdentifier
        )
        login = LoginItemModel(service: SMAppServiceAdapter())
        bridge = SystemEventBridge(engine: engine)

        let front = NSWorkspace.shared.frontmostApplication.map {
            AppIdentity(bundleID: $0.bundleIdentifier, pid: $0.processIdentifier)
        }
        engine.start(frontmost: front)
        bridge.start()
    }
}

@main
struct RemOutApp: App {
    init() {
        // MenuBarExtra создаёт содержимое лениво, а наблюдать за системой
        // нужно с момента запуска, поэтому модель поднимаем здесь.
        _ = AppModel.shared
    }

    var body: some Scene {
        MenuBarExtra("RemOut", systemImage: "keyboard") {
            MenuContent(engine: AppModel.shared.engine, login: AppModel.shared.login)
        }
        .menuBarExtraStyle(.menu)
    }
}
