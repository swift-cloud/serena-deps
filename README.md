# serena-deps

Prebuilt, SHA-256-verified **SE-0482** (`schemaVersion: "1.2"`, `type: "staticLibrary"`) SwiftPM binary dependencies and automated release pipeline for [Serena](https://github.com/swift-cloud/serena):

- **`CSDL3Bin`** — Lean video-only static `SDL3` (`release-3.4.22`, zlib license) across macOS (`arm64`, `x86_64`), Linux (`x86_64`, `aarch64`, built on Ubuntu 22.04 glibc floor with Wayland/X11/xkbcommon dynamically loaded at runtime), and Windows (`x86_64` MSVC `/MD`).
- **`CAccessKitBin`** — Static `accesskit-c` (`0.23.2`, Apache-2.0 / MIT) across macOS (`arm64`, `x86_64`), Linux (`x86_64`), and Windows (`x86_64`, `aarch64`).
- Release archives for **`CWGPUNativeBin`** (`wgpu-native v29.0.1.1`, MIT / Apache-2.0) are also built and hosted on the same GitHub Release and consumed via the separate [`swift-cloud/serena-wgpu-deps`](https://github.com/swift-cloud/serena-wgpu-deps) SwiftPM package so Apple builds using `SerenaMetal` download 0 bytes of `wgpu-native`.
