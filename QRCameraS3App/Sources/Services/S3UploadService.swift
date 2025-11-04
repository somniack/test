//
//  S3UploadService.swift
//  QRCameraS3App
//
//  Service for uploading photos to Amazon S3
//

import Foundation
import AWSS3
import AWSCore
import Combine

class S3UploadService: ObservableObject {
    static let shared = S3UploadService()

    @Published var uploadProgress: [UUID: Double] = [:]
    @Published var uploadError: Error?

    private let config = AppConfig.default
    private var transferUtility: AWSS3TransferUtility?

    private init() {
        configureS3()
    }

    private func configureS3() {
        let credentialsProvider = AWSCognitoCredentialsProvider(
            regionType: .USEast1,
            identityPoolId: config.cognitoIdentityPoolId
        )

        let configuration = AWSServiceConfiguration(
            region: .USEast1,
            credentialsProvider: credentialsProvider
        )

        AWSServiceManager.default().defaultServiceConfiguration = configuration

        AWSS3TransferUtility.register(with: configuration!, forKey: "transfer-utility")
        transferUtility = AWSS3TransferUtility.s3TransferUtility(forKey: "transfer-utility")
    }

    func uploadBatch(_ batch: PhotoBatch, completion: @escaping (Bool, Error?) -> Void) {
        let batchFolder = "batches/\(batch.id.uuidString)/"
        var uploadedCount = 0
        var failedUploads: [Error] = []

        let totalPhotos = batch.photos.count
        guard totalPhotos > 0 else {
            completion(true, nil)
            return
        }

        for photo in batch.photos {
            uploadPhoto(photo, to: batchFolder) { [weak self] success, error in
                if success {
                    uploadedCount += 1
                } else if let error = error {
                    failedUploads.append(error)
                }

                // Update progress
                let progress = Double(uploadedCount + failedUploads.count) / Double(totalPhotos)
                DispatchQueue.main.async {
                    self?.uploadProgress[batch.id] = progress
                }

                // Check if all uploads are complete
                if uploadedCount + failedUploads.count == totalPhotos {
                    DispatchQueue.main.async {
                        if failedUploads.isEmpty {
                            completion(true, nil)
                        } else {
                            completion(false, failedUploads.first)
                        }
                        self?.uploadProgress.removeValue(forKey: batch.id)
                    }
                }
            }
        }
    }

    private func uploadPhoto(_ photo: Photo, to folder: String, completion: @escaping (Bool, Error?) -> Void) {
        guard let transferUtility = transferUtility else {
            completion(false, NSError(domain: "S3Upload", code: -1, userInfo: [NSLocalizedDescriptionKey: "Transfer utility not configured"]))
            return
        }

        let fileURL = URL(fileURLWithPath: photo.localPath)
        let s3Key = "\(folder)\(photo.id.uuidString).jpg"

        let expression = AWSS3TransferUtilityUploadExpression()
        expression.progressBlock = { task, progress in
            // Can track individual photo progress here if needed
        }

        transferUtility.uploadFile(
            fileURL,
            bucket: config.s3BucketName,
            key: s3Key,
            contentType: "image/jpeg",
            expression: expression
        ) { task, error in
            if let error = error {
                completion(false, error)
            } else {
                completion(true, nil)
            }
        }
    }

    func uploadMetadata(for batch: PhotoBatch, completion: @escaping (Bool, Error?) -> Void) {
        guard let transferUtility = transferUtility else {
            completion(false, NSError(domain: "S3Upload", code: -1, userInfo: [NSLocalizedDescriptionKey: "Transfer utility not configured"]))
            return
        }

        // Create metadata JSON
        let metadata: [String: Any] = [
            "batchId": batch.id.uuidString,
            "startTime": ISO8601DateFormatter().string(from: batch.startTime),
            "endTime": batch.endTime != nil ? ISO8601DateFormatter().string(from: batch.endTime!) : "",
            "photoCount": batch.photoCount,
            "qrCodeDetectedAt": batch.qrCodeDetectedAt != nil ? ISO8601DateFormatter().string(from: batch.qrCodeDetectedAt!) : ""
        ]

        guard let jsonData = try? JSONSerialization.data(withJSONObject: metadata) else {
            completion(false, NSError(domain: "S3Upload", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to create metadata"]))
            return
        }

        // Save to temporary file
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("metadata.json")
        do {
            try jsonData.write(to: tempURL)
        } catch {
            completion(false, error)
            return
        }

        let s3Key = "batches/\(batch.id.uuidString)/metadata.json"

        transferUtility.uploadFile(
            tempURL,
            bucket: config.s3BucketName,
            key: s3Key,
            contentType: "application/json",
            expression: nil
        ) { task, error in
            // Clean up temp file
            try? FileManager.default.removeItem(at: tempURL)

            if let error = error {
                completion(false, error)
            } else {
                completion(true, nil)
            }
        }
    }
}
