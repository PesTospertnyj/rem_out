import Carbon
import RemOutCore

@MainActor
final class TISInputSources: InputSourceProvider {

    func current() -> InputSource? {
        guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else { return nil }
        return Self.makeSource(source)
    }

    func enabled() -> [InputSource] {
        let filter: [String: Any] = [
            kTISPropertyInputSourceCategory as String: kTISCategoryKeyboardInputSource as String,
            kTISPropertyInputSourceIsSelectCapable as String: true,
        ]
        guard let list = TISCreateInputSourceList(filter as CFDictionary, false)?
            .takeRetainedValue() as? [TISInputSource]
        else { return [] }

        let allowedTypes: Set<String> = [
            kTISTypeKeyboardLayout as String,
            kTISTypeKeyboardInputMode as String,
            kTISTypeKeyboardInputMethodWithoutModes as String,
        ]

        let dictationIDMarker = "ironwood"

        return list.compactMap { source in
            guard let type = Self.string(source, kTISPropertyInputSourceType),
                  allowedTypes.contains(type),
                  let result = Self.makeSource(source),
                  !result.id.contains(dictationIDMarker)
            else { return nil }
            return result
        }
    }

    func select(id: String) -> Bool {
        let filter = [kTISPropertyInputSourceID as String: id] as CFDictionary
        guard let list = TISCreateInputSourceList(filter, false)?.takeRetainedValue() as? [TISInputSource],
              let source = list.first
        else { return false }
        return TISSelectInputSource(source) == noErr
    }

    private static func makeSource(_ source: TISInputSource) -> InputSource? {
        guard let id = string(source, kTISPropertyInputSourceID) else { return nil }
        let name = string(source, kTISPropertyLocalizedName) ?? id
        return InputSource(id: id, name: name)
    }

    private static func string(_ source: TISInputSource, _ key: CFString) -> String? {
        guard let raw = TISGetInputSourceProperty(source, key) else { return nil }
        return Unmanaged<CFString>.fromOpaque(raw).takeUnretainedValue() as String
    }
}
