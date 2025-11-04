//
//  AppConfig.swift
//  QRCameraS3App
//
//  Configuration model for app settings
//

import Foundation

struct AppConfig: Codable {
    // AWS Configuration
    var cognitoUserPoolId: String
    var cognitoClientId: String
    var cognitoIdentityPoolId: String
    var awsRegion: String
    var s3BucketName: String

    // Camera Configuration
    var captureIntervalSeconds: Double
    var qrCodePauseDuration: Double
    var compressionQuality: Double
    var maxPhotoResolution: Int

    static let `default` = AppConfig(
        cognitoUserPoolId: "YOUR_USER_POOL_ID",
        cognitoClientId: "YOUR_CLIENT_ID",
        cognitoIdentityPoolId: "YOUR_IDENTITY_POOL_ID",
        awsRegion: "us-east-1",
        s3BucketName: "YOUR_S3_BUCKET_NAME",
        captureIntervalSeconds: 2.0,
        qrCodePauseDuration: 5.0,
        compressionQuality: 0.8,
        maxPhotoResolution: 2048
    )
}
