# MacTerm engineering handoff

Updated 2026-12-30. The goal is a macOS connection manager limited to SSH, SFTP, RDP and VNC. One machine can have different ports for each service. Keep frequent operations visible and advanced settings optional.

## Git history

- Work on `development/native`. The first prototype commit is `de54aa7`.
- The original beta is preserved on `archive/beta-0.5.0-beta.1` at `9c1e16f05d9277790c77ce4cf1f533481d99c44a`. The archive is an ordinary branch. Leave it and main untouched during prototyping.
- Legacy Electron code and packaging instructions remain outside Native. The legacy Deno and npm workflows do not validate the prototype. Retire them before merging or releasing.

## Build and use

Use macOS 13 or later with Swift 5.9 or newer and Xcode command line tools. No external Swift packages are required.

```sh
cd Native
swift test
swift build -c release
swift run MacTerm
```

The SwiftUI window creates, searches, edits and deletes local profiles. It displays service preferences and ports. There is no GUI connection action yet. Linux builds the shared code and a desktop placeholder only. Use the CLI from an interactive terminal, replacing the example host and user with an authorized destination.

```sh
cd Native
swift run mt-connect ssh lab.example operator 22
swift run mt-connect sftp lab.example operator 2222
```

## Decisions and limits

- SwiftUI and AppKit are provisional. Keep the protocol layer independent of views. Validate embedded display, keyboard handling, distribution and license requirements before committing to a native rewrite. Electron with modern tooling remains the fallback.
- The CLI replaces itself with the system OpenSSH client using an argument vector. SSH and SFTP use separate executables. OpenSSH handles interactive prompts, local keys, agent authentication and known hosts. Verify first-use fingerprints independently. Forwarding is disabled. The prototype bypasses user and system SSH configuration to avoid implicit proxies and commands. Managed deployments must review system policy before use.
- Profiles live in `~/Library/Application Support/MacTermNative/profiles.json`. Names, hosts, usernames and ports are plaintext. No secret fields or legacy vault imports. Never put credentials in those fields. The prototype currently requires an SSH-compatible username for all profiles. Revisit domain users and username-free VNC before enabling remote desktops.
- Use Keychain references for future credentials. Keep all secrets out of process arguments, exports and logs. No paid signing, publishing, provisioning or migration is configured.

## Verification record

Swift 6.0.3 on Debian x86_64 passed seven XCTest cases and a release build. Tests cover SSH and SFTP arguments, IPv6 handling, invalid destinations, profile round trips, invalid edits and damaged storage. A disposable loopback OpenSSH daemon with temporary keys accepted an SSH command. After forcing internal SFTP, upload and download matched byte for byte. Both clients rejected a mismatched known host key. These integration checks were manual in an isolated environment.

Check the [macOS workflow](https://github.com/ResonantEcho/MacTerm/actions/runs/52837196703) for the first native build. A passing compile does not verify UI behavior. On a Mac, create two profiles, change a port, filter, edit, relaunch and confirm persistence. Verify cancel and delete behavior and failure handling using a disposable local account.

## Next milestones

1. Confirm macOS build and UI smoke tests. Prototype embedded RDP following [the FreeRDP plan](RDP.md). Require a working arm64 build without XQuartz, with trusted server identity and clean disconnect.
2. Compare an embedded terminal with an interactive PTY against the CLI baseline. Test first trust, changed keys, resize, tab changes and disconnect. Keep standalone SFTP independent of shell access. Pick a structured transfer API before adding a browser.
3. Evaluate native VNC versus a locally bundled noVNC view with restricted navigation and an authenticated per-session bridge. Test input, display scaling, reconnect and teardown. Record exact dependency licenses before adoption.
4. Record the architecture decision after the protocol experiments. Add Keychain, tab lifecycle and transfers before optional features. Validate release packaging on clean Apple Silicon hardware.
