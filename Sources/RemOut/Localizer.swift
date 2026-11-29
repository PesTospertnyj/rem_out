import Foundation
import RemOutCore
import SwiftUI

/// Looks strings up in `<code>.lproj` inside the app bundle. The system picks its own language,
/// so the table for the chosen one is loaded by hand: that is what makes the in-app picker work.
///
/// A key missing from the table comes back unchanged; `LocalizerTests` keeps the tables in sync.
struct Localizer {
    private let bundle: Bundle

    init(language: AppLanguage, resourcesURL: URL? = Bundle.main.resourceURL) {
        bundle = resourcesURL
            .flatMap { Bundle(url: $0.appendingPathComponent("\(language.rawValue).lproj")) }
            ?? .main
    }

    func callAsFunction(_ key: String, _ args: CVarArg...) -> String {
        let format = bundle.localizedString(forKey: key, value: nil, table: nil)
        return args.isEmpty ? format : String(format: format, arguments: args)
    }
}

extension EnvironmentValues {
    @Entry var l10n = Localizer(language: .english)
}
