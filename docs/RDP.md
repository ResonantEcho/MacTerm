# Embedded RDP feasibility

**Status** Research only. No native RDP build or remote session has been verified.

[FreeRDP documents arm64 builds on macOS](https://github.com/FreeRDP/FreeRDP/wiki/Compilation#macos-specifics). This makes an embedded client plausible. The beta launches an external process. [Homebrew packages the X11 client](https://formulae.brew.sh/formula/freerdp), so installing it does not establish that an embedded, self-contained app works.

## Smallest experiment

1. Select a patched [FreeRDP release](https://github.com/FreeRDP/FreeRDP/releases), record its commit and source digest, and build the client libraries and WinPR with CMake for arm64. Exclude X11, GUI executables, servers, unnecessary channels and optional codecs. Record the actual CMake cache and dependency versions.
2. Wrap the pinned headers in a small C target. Give each session an opaque handle, a serial worker for network events and input, and a cancellation signal. Keep all pointers within the wrapper. Pass credentials in memory only. Require NLA and valid server identity. Reject unknown or changed certificates in [verification callbacks](https://pub.freerdp.com/api/freerdp_8h.html). Disable all resource redirection for this experiment.
3. Start with a fixed 1280 × 720 desktop. On paint completion, validate [GDI buffer dimensions, stride and pixel format](https://pub.freerdp.com/api/structrdp__gdi.html) with checked arithmetic. Copy into an owned frame before leaving the callback. Keep only the latest pending frame. Present via Core Graphics in an AppKit view on the main thread. Map pointer coordinates through the displayed image bounds and send key releases on focus loss.
4. On close, cancel pending I/O, drain callbacks and free the context on its worker. Discard stale frames using the session ID. Defer dynamic resolution and clipboard until this path passes.

## Acceptance tests

Use an authorized Windows lab host and disposable credentials. Record Mac model, OS, host build, app commit and results. All tests pending.

- Launch the packaged app on a clean Apple Silicon Mac without Homebrew, XQuartz or Rosetta. Inspect each bundled binary with `file` and `otool -L`. Require arm64 slices and no developer-machine library paths.
- Connect to a trusted NLA host. Verify the desktop appears inside a tab. Type into a text editor, click all four corners and switch tabs while holding Shift. Require correct coordinates and no stuck modifiers.
- Repeat with an untrusted chain, hostname mismatch, expired certificate and incorrect password. Require a clear failure for each with no downgrade. Check process arguments, logs and saved profiles for the disposable secret.
- Cancel while connecting, interrupt the network during a session and close one of two active tabs. Require responsive UI, isolated sessions and no callbacks after teardown. Repeat 20 connect/close cycles under Instruments and confirm no accumulating contexts or sockets.

## Distribution gate

[FreeRDP](https://github.com/FreeRDP/FreeRDP) uses [Apache 2.0](https://www.apache.org/licenses/LICENSE-2.0). For redistribution include the license, preserve applicable notices and attribution, mark modified files and carry forward relevant NOTICE content if supplied. Inventory every linked library and bundled channel separately, including TLS and codec dependencies. Record licenses, required notices and any unresolved distribution conditions before shipping. Keep the adapter experimental until the packaging and session checks pass.
