// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to
// build this package.
//
// otp_autofill_field — iOS Swift Package (parallel to the CocoaPods podspec).
//
// This lets the plugin be consumed via Swift Package Manager (the default in
// Flutter 3.44+). Apps still using CocoaPods keep using
// `ios/otp_autofill_field.podspec` and ignore this manifest entirely, so both
// integration paths coexist. The native class is an empty no-op — OTP autofill
// on iOS is pure Flutter (AutofillHints.oneTimeCode); the SMS Retriever is
// Android-only.
import PackageDescription

let package = Package(
    name: "otp_autofill_field",
    platforms: [
        .iOS("13.0")
    ],
    products: [
        .library(name: "otp-autofill-field", targets: ["otp_autofill_field"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "otp_autofill_field",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ]
        )
    ]
)
