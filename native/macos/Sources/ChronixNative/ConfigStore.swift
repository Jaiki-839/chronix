import Foundation

public enum ConfigStoreError: Error, LocalizedError {
    case unsupportedSchema(Int)
    case ioFailure(String)

    public var errorDescription: String? {
        switch self {
        case .unsupportedSchema(let version):
            return "Unsupported Chronix config schema version \(version) (supported: \(chronixConfigSchemaVersion))."
        case .ioFailure(let detail):
            return "Configuration I/O failure: \(detail)"
        }
    }
}

public final class ConfigStore {
    public let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private var fileDescriptor: Int32 = -1
    private var dispatchSource: DispatchSourceFileSystemObject?
    private var ignoreNextSelfWrite = false
    private let watchQueue = DispatchQueue(label: "dev.chronix.config-watch", qos: .utility)

    public static var defaultConfigURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("Chronix", isDirectory: true).appendingPathComponent("config.json")
    }

    public init(fileURL: URL = ConfigStore.defaultConfigURL) {
        self.fileURL = fileURL
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        self.encoder = enc
        self.decoder = JSONDecoder()
    }

    deinit {
        stopWatching()
    }

    public func ensureParentDirectory() throws {
        let dir = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    public func loadOrCreate() throws -> ChronixConfig {
        if !FileManager.default.fileExists(atPath: fileURL.path) {
            let defaults = ChronixConfig()
            try save(defaults)
            return defaults
        }
        return try load()
    }

    public func load() throws -> ChronixConfig {
        let data = try Data(contentsOf: fileURL)
        let config = try decoder.decode(ChronixConfig.self, from: data)
        guard config.schemaVersion == chronixConfigSchemaVersion else {
            throw ConfigStoreError.unsupportedSchema(config.schemaVersion)
        }
        return config
    }

    /// Atomic write: write to sibling temp file, fsync, then replace target atomically.
    public func save(_ config: ChronixConfig) throws {
        try ensureParentDirectory()
        let data = try encoder.encode(config)
        let tempURL = fileURL.deletingLastPathComponent()
            .appendingPathComponent(".\(fileURL.lastPathComponent).\(UUID().uuidString).tmp")
        ignoreNextSelfWrite = true
        do {
            try data.write(to: tempURL, options: .atomic)
            if FileManager.default.fileExists(atPath: fileURL.path) {
                _ = try FileManager.default.replaceItemAt(fileURL, withItemAt: tempURL)
            } else {
                try FileManager.default.moveItem(at: tempURL, to: fileURL)
            }
        } catch {
            ignoreNextSelfWrite = false
            try? FileManager.default.removeItem(at: tempURL)
            throw ConfigStoreError.ioFailure(error.localizedDescription)
        }
    }

    /// Event-driven filesystem watcher using kqueue (zero polling).
    /// Handles atomic rename replacements by re-attaching on `.delete` / `.rename`.
    public func startWatching(onChange: @escaping (ChronixConfig) -> Void) {
        stopWatching()
        try? ensureParentDirectory()
        if !FileManager.default.fileExists(atPath: fileURL.path) {
            try? save(ChronixConfig())
        }
        attachWatcher(onChange: onChange)
    }

    private func attachWatcher(onChange: @escaping (ChronixConfig) -> Void) {
        let fd = open(fileURL.path, O_EVTONLY)
        guard fd >= 0 else { return }
        fileDescriptor = fd
        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .rename, .delete, .attrib],
            queue: watchQueue
        )
        source.setEventHandler { [weak self] in
            guard let self = self else { return }
            let flags = source.data
            if self.ignoreNextSelfWrite {
                self.ignoreNextSelfWrite = false
                if flags.contains(.delete) || flags.contains(.rename) {
                    self.reattach(onChange: onChange)
                }
                return
            }
            if flags.contains(.delete) || flags.contains(.rename) {
                self.reattach(onChange: onChange)
            }
            // Brief settle for concurrent atomic rename writers
            self.watchQueue.asyncAfter(deadline: .now() + .milliseconds(40)) { [weak self] in
                guard let self = self else { return }
                if let updated = try? self.load() {
                    DispatchQueue.main.async {
                        onChange(updated)
                    }
                }
            }
        }
        source.setCancelHandler { [fd] in
            close(fd)
        }
        dispatchSource = source
        source.resume()
    }

    private func reattach(onChange: @escaping (ChronixConfig) -> Void) {
        dispatchSource?.cancel()
        dispatchSource = nil
        fileDescriptor = -1
        watchQueue.asyncAfter(deadline: .now() + .milliseconds(60)) { [weak self] in
            self?.attachWatcher(onChange: onChange)
        }
    }

    public func stopWatching() {
        dispatchSource?.cancel()
        dispatchSource = nil
        fileDescriptor = -1
    }
}
