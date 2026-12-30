import Foundation
import XCTest
import MacTermCore

final class ProfileTests: XCTestCase {
    private var url: URL!
    private var machine = Machine()

    override func setUp() {
        url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("profiles.json")
        machine.name = "Build host"
        machine.user = "dev"
        machine.host = "lab.example"
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }

    func testRoundTrip() throws {
        let store = ProfileFile(url: url)
        XCTAssertEqual(try store.load(), [])
        machine.preferred = .sftp
        machine.ports["SFTP"] = 2222
        try store.save([machine])
        XCTAssertEqual(try store.load(), [machine])
        XCTAssertEqual(Service.allCases.map(machine.port), [22, 2222, 3389, 5900])
        XCTAssertTrue(machine.matches("BUILD"))
        XCTAssertTrue(machine.matches("EXAMPLE"))
        XCTAssertFalse(machine.matches("production"))
        try store.save([])
        XCTAssertEqual(try store.load(), [])
    }

    func testInvalidEditsPreservePreviousFile() throws {
        let store = ProfileFile(url: url)
        try store.save([machine])
        let original = machine
        XCTAssertThrowsError(try store.save([machine, machine]))
        for invalid in [["RDP": 0], ["VNC": 65536], ["FTP": 21]] {
            machine.ports = invalid
            XCTAssertThrowsError(try store.save([machine]))
        }
        XCTAssertEqual(try store.load(), [original])
    }

    func testCorruptionIsNotAnEmptyList() throws {
        let store = ProfileFile(url: url)
        try store.save([machine])
        try Data("broken".utf8).write(to: url)
        XCTAssertThrowsError(try store.load())
    }
}
