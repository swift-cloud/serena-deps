// swift-tools-version: 6.4
import PackageDescription

let baseURL = "https://github.com/swift-cloud/serena-deps/releases/download/deps-2026.12.1"

#if os(macOS)
  let accessKitURL = "\(baseURL)/SerenaAccessKit-macos.artifactbundle.zip"
  let accessKitChecksum = "11487ebd16f21975edbf3a126b86768cce6f87d88db2dae78786a35e914f14f3"
#elseif os(Linux)
  let accessKitURL = "\(baseURL)/SerenaAccessKit-linux.artifactbundle.zip"
  let accessKitChecksum = "0256dfef2a10c13a27770e6ab03f65fb2cb691ea7eea35e634f7bffbbd940e48"
#elseif os(Windows)
  let accessKitURL = "https://github.com/swift-cloud/serena-deps/releases/download/deps-2026.12.2/SerenaAccessKit-windows.artifactbundle.zip"
  let accessKitChecksum = "d74b338d7bdaff30bcf37eb1336c2537296a3b5f637de27621c773f9f84aa323"
#else
  let accessKitURL = "\(baseURL)/SerenaAccessKit-all.artifactbundle.zip"
  let accessKitChecksum = "7ff1ac2325e564aad98f80de9ec929f1a47139d72232cdc3ccd6acc84d5bb287"
#endif

let package = Package(
  name: "serena-deps",
  products: [
    .library(name: "CSDL3Bin", targets: ["CSDL3Bin"]),
    .library(name: "CAccessKitBin", targets: ["CAccessKitBin"]),
  ],
  targets: [
    .binaryTarget(
      name: "CSDL3Bin",
      url: "\(baseURL)/SerenaSDL3.artifactbundle.zip",
      checksum: "90f5eab41cc939004eedcec75a03a3787fd59921501f5b5edf9683e7ccaff651"
    ),
    .binaryTarget(
      name: "CAccessKitBin",
      url: accessKitURL,
      checksum: accessKitChecksum
    ),
  ]
)
