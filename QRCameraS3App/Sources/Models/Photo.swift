//
//  Photo.swift
//  QRCameraS3App
//
//  Model representing a single photo
//

import Foundation
import UIKit

struct Photo: Identifiable, Codable {
    let id: UUID
    let timestamp: Date
    let localPath: String
    var isUploaded: Bool
    var s3Key: String?
    var compressionQuality: CGFloat

    init(id: UUID = UUID(), timestamp: Date = Date(), localPath: String, compressionQuality: CGFloat = 0.8) {
        self.id = id
        self.timestamp = timestamp
        self.localPath = localPath
        self.isUploaded = false
        self.compressionQuality = compressionQuality
    }
}
