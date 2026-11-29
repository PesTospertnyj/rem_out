import Foundation
import RemOutCore

/// `--export-iconset <dir>` renders the baked icon and exits; scripts/bundle.sh uses it to build AppIcon.icns.
@main
enum Launcher {
    @MainActor
    static func main() {
        let args = CommandLine.arguments
        if let flag = args.firstIndex(of: "--export-iconset") {
            guard args.indices.contains(flag + 1) else {
                FileHandle.standardError.write(Data("--export-iconset требует путь к папке\n".utf8))
                exit(2)
            }
            do {
                try IconRenderer.writeIconset(
                    id: .bundledDefault,
                    to: URL(fileURLWithPath: args[flag + 1])
                )
                exit(0)
            } catch {
                FileHandle.standardError.write(Data("Ошибка экспорта иконки: \(error)\n".utf8))
                exit(1)
            }
        }
        RemOutApp.main()
    }
}
