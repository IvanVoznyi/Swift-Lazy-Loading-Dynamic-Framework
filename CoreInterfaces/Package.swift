// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "CoreInterfaces",
    platforms: [
        .iOS(.v17),
        .macOS(.v15)
    ],
    products: [
        // MUST be dynamic: the host app and each lazily loaded framework need to
        // share ONE copy of the FeaturePlugin protocol metadata. If it were linked
        // statically into both, the runtime `as? any FeaturePlugin.Type` cast in
        // the host would fail because each binary would carry its own, distinct
        // protocol descriptor.
        .library(name: "CoreInterfaces", type: .dynamic, targets: ["CoreInterfaces"])
    ],
    targets: [
        .target(name: "CoreInterfaces")
    ]
)
