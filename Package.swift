// swift-tools-version: 6.4
import PackageDescription

let baseURL = "https://github.com/swift-cloud/serena-deps/releases/download/deps-2026.12.0"

#if os(macOS)
  let accessKitURL = "\(baseURL)/SerenaAccessKit-macos.artifactbundle.zip"
  let accessKitChecksum = "8d446a5917e3a8de7a7be1b4b3ea7680a7e8313990a559c84b6e87f758443c33"
#elseif os(Linux)
  let accessKitURL = "\(baseURL)/SerenaAccessKit-linux.artifactbundle.zip"
  let accessKitChecksum = "e9df598e463f495424e7ecf5e68fed5822411fa05c21f2dfc5b35e6ba0f74d4d"
#elseif os(Windows)
  let accessKitURL = "\(baseURL)/SerenaAccessKit-windows.artifactbundle.zip"
  let accessKitChecksum = "235c052bfce743fe2a1d6f099d993b11eadbeb1401c73288a60a1ffea174c58a"
#else
  let accessKitURL = "\(baseURL)/SerenaAccessKit-all.artifactbundle.zip"
  let accessKitChecksum = "626a629c1c8966e617ae33b65e4d327529c71006584b79c3ac4703925229ce5b"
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
      checksum: "3d209ab24261466832d84895dcb5d824664cbc26cc2334168ecd73f35e047c63"
    ),
    .binaryTarget(
      name: "CAccessKitBin",
      url: accessKitURL,
      checksum: accessKitChecksum
    ),
  ]
)
