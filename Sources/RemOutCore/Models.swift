/// Источник ввода (раскладка или режим метода ввода).
public struct InputSource: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }
}

/// Запись карты «приложение → раскладка» для показа в окне настроек.
public struct RememberedApp: Hashable, Sendable {
    public let key: String
    public let sourceID: String

    public init(key: String, sourceID: String) {
        self.key = key
        self.sourceID = sourceID
    }
}

/// Идентификация запущенного приложения. Ключ в карте: bundle ID, иначе PID.
public struct AppIdentity: Hashable, Sendable {
    public let bundleID: String?
    public let pid: Int32

    public init(bundleID: String?, pid: Int32) {
        self.bundleID = bundleID
        self.pid = pid
    }

    public var key: String {
        bundleID ?? "pid:\(pid)"
    }
}
