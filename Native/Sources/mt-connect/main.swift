import Foundation
import MacTermCore
#if canImport(Darwin)
import Darwin
#else
import Glibc
#endif

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

let args = CommandLine.arguments
guard (4...5).contains(args.count), ["ssh", "sftp"].contains(args[1]),
      let port = Int(args.count == 5 ? args[4] : "22") else {
    fail("Usage: mt-connect ssh|sftp HOST USER [PORT]")
}
do {
    let plan = try OpenSSH.plan(host: args[2], user: args[3], port: port, sftp: args[1] == "sftp")
    var argv = ([plan.executable] + plan.arguments).map { strdup($0) }
    guard !argv.contains(where: { $0 == nil }) else { fail("Allocation failed") }
    argv.append(nil)
    _ = execv(plan.executable, &argv)
    perror("OpenSSH")
    exit(1)
} catch { fail("Invalid host, username or port.") }
