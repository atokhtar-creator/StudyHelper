// swift-tools-version: 5.9
import PackageDescription
import AppleProductTypes

let package = Package(
    name: "StudyHelper",
    platforms: [.iOS("17.0")],
    products: [
        .iOSApplication(
            name: "StudyHelper",
            targets: ["AppModule"],
            bundleIdentifier: "com.atokhtar.studyhelper",
            teamIdentifier: "",
            displayVersion: "1.0",
            bundleVersion: "1",
            appIcon: .placeholder(icon: .pencil),
            accentColor: .presetColor(.indigo),
            supportedDeviceFamilies: [.phone, .pad],
            supportedInterfaceOrientations: [
                .portrait,
                .landscapeRight,
                .landscapeLeft,
                .portraitUpsideDown(.when(deviceFamilies: [.pad]))
            ]
        )
    ],
    targets: [
        .executableTarget(name: "AppModule", path: "Sources")
    ]
)
