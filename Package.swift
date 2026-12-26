// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "CtrlRueditas",
  platforms: [.macOS("26.0")],
  targets: [
    .executableTarget(
      name: "CtrlRueditas"
    ),
    .testTarget(
      name: "CtrlRueditasTests",
      dependencies: ["CtrlRueditas"]
    ),
  ],
  swiftLanguageModes: [.v5]
)
