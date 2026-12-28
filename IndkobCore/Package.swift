// swift-tools-version: 6.0
import PackageDescription

// The dependency list of each target is the architecture: a layer can only
// import the layers named here, and the compiler enforces it.
let package = Package(
    name: "IndkobCore",
    defaultLocalization: "da",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "IndkobCore", targets: ["ShoppingDomain", "ShoppingStorage", "ShoppingFeatures"])
    ],
    targets: [
        .target(name: "ShoppingDomain"),
        .target(name: "ShoppingStorage", dependencies: ["ShoppingDomain"]),
        .target(name: "ShoppingFeatures", dependencies: ["ShoppingDomain"]),
        .testTarget(
            name: "IndkobCoreTests",
            dependencies: ["ShoppingDomain", "ShoppingStorage", "ShoppingFeatures"]
        )
    ]
)
