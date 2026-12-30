import Foundation

public enum Service: String, Codable, CaseIterable, Identifiable {
    case ssh = "SSH", sftp = "SFTP", rdp = "RDP", vnc = "VNC"
    public var id: String { rawValue }
    public var defaultPort: Int {
        switch self {
        case .ssh, .sftp: return 22
        case .rdp: return 3389
        case .vnc: return 5900
        }
    }
}

public struct Machine: Codable, Identifiable, Equatable {
    public let id: UUID
    public var name = ""
    public var host = ""
    public var user = ""
    public var preferred = Service.ssh
    public var ports: [String: Int] = [:]

    public init(id: UUID = UUID()) { self.id = id }

    public func port(_ service: Service) -> Int {
        ports[service.rawValue] ?? service.defaultPort
    }

    public func matches(_ query: String) -> Bool {
        query.isEmpty || [name, host, user].contains { $0.localizedCaseInsensitiveContains(query) }
    }

    public enum Problem: LocalizedError {
        case invalid, duplicate
        public var errorDescription: String? {
            switch self {
            case .invalid: return "Enter a name, host, username and valid ports from 1 to 65535."
            case .duplicate: return "Duplicate machine IDs in the profile file."
            }
        }
    }

    public func validate() throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              ports.allSatisfy({ Service(rawValue: $0.key) != nil && (1...65535).contains($0.value) })
        else { throw Problem.invalid }
        // The prototype shares a single SSH-compatible login across services.
        _ = try OpenSSH.plan(host: host, user: user, port: port(.ssh), sftp: false)
    }
}

public struct ProfileFile {
    public let url: URL
    public init(url: URL) { self.url = url }

    private func checked(_ machines: [Machine]) throws -> [Machine] {
        guard Set(machines.map { $0.id }).count == machines.count else { throw Machine.Problem.duplicate }
        for machine in machines { try machine.validate() }
        return machines
    }

    public func load() throws -> [Machine] {
        do {
            return try checked(JSONDecoder().decode([Machine].self, from: Data(contentsOf: url)))
        } catch CocoaError.fileReadNoSuchFile { return [] }
    }

    public func save(_ machines: [Machine]) throws {
        let data = try JSONEncoder().encode(checked(machines))
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try data.write(to: url, options: .atomic)
    }
}
