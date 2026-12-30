import XCTest
import MacTermCore

final class OpenSSHTests: XCTestCase {
    func testSSHUsesExplicitPortAndInteractiveTrust() throws {
        let plan = try OpenSSH.plan(host: "lab.example.", user: "dev_ops", port: 2222, sftp: false)
        XCTAssertEqual(plan.executable, "/usr/bin/ssh")
        XCTAssertEqual(plan.arguments, [
            "-F", "/dev/null", "-o", "StrictHostKeyChecking=ask",
            "-o", "ForwardAgent=no", "-o", "ClearAllForwardings=yes",
            "-p", "2222", "dev_ops@lab.example."
        ])
    }

    func testSFTPUsesOwnExecutableAndUppercasePort() throws {
        let plan = try OpenSSH.plan(host: "192.0.2.3", user: "sam", port: 65535, sftp: true)
        XCTAssertEqual(plan.executable, "/usr/bin/sftp")
        XCTAssertEqual(Array(plan.arguments.suffix(3)), ["-P", "65535", "sam@192.0.2.3"])
        XCTAssertTrue(plan.arguments.contains("StrictHostKeyChecking=ask"))
    }

    func testIPv6Normalization() throws {
        for host in ["2001:db8::1", "[2001:db8::1]"] {
            let ssh = try OpenSSH.plan(host: host, user: "sam", port: 1, sftp: false)
            let sftp = try OpenSSH.plan(host: host, user: "sam", port: 1, sftp: true)
            XCTAssertEqual(ssh.arguments.last, "sam@2001:db8::1")
            XCTAssertEqual(sftp.arguments.last, "sam@[2001:db8::1]")
        }
    }

    func testRejectAmbiguousDestinationsAndOptions() {
        for host in ["", "-v", "bad host", "host:22", "user@host", "host:/file",
                     "host\n", "::1\0tail", "a..b", "a..", "[::1]:22", String(repeating: "a", count: 64)] {
            XCTAssertThrowsError(try OpenSSH.plan(host: host, user: "sam", port: 22, sftp: true))
        }
        for user in ["", "-v", "a@b", "a b", "a\n", "a:b", "a/"] {
            XCTAssertThrowsError(try OpenSSH.plan(host: "lab", user: user, port: 22, sftp: false))
        }
        for port in [-1, 0, 65536] {
            XCTAssertThrowsError(try OpenSSH.plan(host: "lab", user: "sam", port: port, sftp: false))
        }
    }
}
