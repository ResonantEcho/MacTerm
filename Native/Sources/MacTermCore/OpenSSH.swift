import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

public enum OpenSSH {
    public enum ValidationError: LocalizedError {
        case host, user, port

        public var errorDescription: String? {
            switch self {
            case .host: return "Enter a DNS name, IPv4 address, or IPv6 address without a port."
            case .user: return "Enter a username containing letters, digits, dots, underscores, or hyphens."
            case .port: return "Enter a port from 1 through 65535."
            }
        }
    }

    /// Pass directly to Process using an interactive PTY. Never join arguments into shell text.
    public static func plan(host: String, user: String, port: Int, sftp: Bool) throws
        -> (executable: String, arguments: [String]) {
        guard (1...65535).contains(port) else { throw ValidationError.port }
        guard !user.isEmpty, !user.hasPrefix("-"),
              user.utf8.allSatisfy({ isNameByte($0) || $0 == 46 || $0 == 95 })
        else { throw ValidationError.user }

        let target = try destination(host, sftp: sftp)
        // Ignore inherited aliases, proxy commands and forwarding rules. Keep OpenSSH's
        // default known_hosts paths and let it present trust prompts on the session PTY.
        let arguments = [
            "-F", "/dev/null",
            "-o", "StrictHostKeyChecking=ask",
            "-o", "ForwardAgent=no",
            "-o", "ClearAllForwardings=yes",
            sftp ? "-P" : "-p", String(port),
            "\(user)@\(target)"
        ]
        return (sftp ? "/usr/bin/sftp" : "/usr/bin/ssh", arguments)
    }

    private static func isNameByte(_ byte: UInt8) -> Bool {
        (65...90).contains(byte) || (97...122).contains(byte) ||
        (48...57).contains(byte) || byte == 45
    }

    private static func destination(_ host: String, sftp: Bool) throws -> String {
        if host.contains(":") {
            let address = host.hasPrefix("[") && host.hasSuffix("]")
                ? String(host.dropFirst().dropLast()) : host
            var value = in6_addr()
            guard !address.utf8.contains(0),
                  address.withCString({ inet_pton(AF_INET6, $0, &value) }) == 1
            else { throw ValidationError.host }
            // sftp interprets a colon outside brackets as a remote path separator.
            return sftp ? "[\(address)]" : address
        }
        let name = host.hasSuffix(".") ? host.dropLast() : host[...]
        guard !name.isEmpty, name.utf8.count <= 253,
              name.split(separator: ".", omittingEmptySubsequences: false).allSatisfy({
                  (1...63).contains($0.utf8.count) && !$0.hasPrefix("-") &&
                  !$0.hasSuffix("-") && $0.utf8.allSatisfy(isNameByte)
              })
        else { throw ValidationError.host }
        return host
    }
}
