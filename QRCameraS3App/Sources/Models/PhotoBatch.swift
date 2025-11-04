//
//  PhotoBatch.swift
//  QRCameraS3App
//
//  Model representing a batch of photos grouped by QR code detection
//

import Foundation

enum BatchStatus: String, Codable {
    case capturing
    case paused
    case pendingApproval
    case approved
    case uploaded
    case rejected
}

struct PhotoBatch: Identifiable, Codable {
    let id: UUID
    let startTime: Date
    var endTime: Date?
    var photos: [Photo]
    var status: BatchStatus
    var qrCodeDetectedAt: Date?

    init(id: UUID = UUID(), startTime: Date = Date()) {
        self.id = id
        self.startTime = startTime
        self.photos = []
        self.status = .capturing
    }

    var photoCount: Int {
        photos.count
    }

    var thumbnailPhoto: Photo? {
        photos.first
    }

    mutating func addPhoto(_ photo: Photo) {
        photos.append(photo)
    }

    mutating func complete() {
        endTime = Date()
        status = .pendingApproval
    }

    mutating func approve() {
        status = .approved
    }

    mutating func reject() {
        status = .rejected
    }

    mutating func markAsUploaded() {
        status = .uploaded
    }
}
