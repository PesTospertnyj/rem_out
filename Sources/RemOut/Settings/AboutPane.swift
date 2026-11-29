import Foundation
import RemOutCore
import SwiftUI

/// «О программе»: выбранная иконка, версия и честная строка о том, что хранится на диске.
struct AboutPane: View {
    let appearance: AppearanceModel

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    var body: some View {
        VStack(spacing: 12) {
            AppIconView(id: appearance.appIconID, size: 96)
                .shadow(color: .black.opacity(0.25), radius: 8, y: 4)

            Text("RemOut \(version)")
                .font(.title2.bold())
                .accessibilityIdentifier("about.version")

            Text("Запоминает раскладку клавиатуры для каждого приложения отдельно. Ничего не пишется на диск, кроме выбранной раскладки по умолчанию и выбора иконок.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 380)
                .accessibilityIdentifier("about.privacy")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
