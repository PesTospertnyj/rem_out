import Foundation
import RemOutCore

/// Точка входа. Служебный режим `--export-iconset <dir>` рисует вшитую иконку и выходит:
/// его вызывает scripts/bundle.sh, чтобы собрать AppIcon.icns без внешних ассетов.
/// Иначе запускается обычное приложение.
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
