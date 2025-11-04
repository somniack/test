// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "QRCameraS3App",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(
            name: "QRCameraS3App",
            targets: ["QRCameraS3App"]
        ),
    ],
    dependencies: [
        // AWS SDK for iOS
        .package(
            url: "https://github.com/aws-amplify/aws-sdk-ios-spm.git",
            from: "2.33.0"
        ),
    ],
    targets: [
        .target(
            name: "QRCameraS3App",
            dependencies: [
                .product(name: "AWSCore", package: "aws-sdk-ios-spm"),
                .product(name: "AWSCognitoIdentityProvider", package: "aws-sdk-ios-spm"),
                .product(name: "AWSS3", package: "aws-sdk-ios-spm"),
            ],
            path: "QRCameraS3App/Sources"
        ),
        .testTarget(
            name: "QRCameraS3AppTests",
            dependencies: ["QRCameraS3App"],
            path: "QRCameraS3App/Tests"
        ),
    ]
)
