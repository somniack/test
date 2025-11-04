//
//  PhotoBatchManager.swift
//  QRCameraS3App
//
//  Service for managing photo batches with local storage
//

import Foundation
import UIKit
import Combine

class PhotoBatchManager: ObservableObject {
    static let shared = PhotoBatchManager()

    @Published var batches: [PhotoBatch] = []
    @Published var currentBatch: PhotoBatch?

    private let fileManager = FileManager.default
    private let batchesFileName = "batches.json"
    private let imageCompressionService = ImageCompressionService.shared

    private var batchesURL: URL {
        let documentsDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documentsDirectory.appendingPathComponent(batchesFileName)
    }

    private var photosDirectory: URL {
        let documentsDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let photosDir = documentsDirectory.appendingPathComponent("Photos")

        if !fileManager.fileExists(atPath: photosDir.path) {
            try? fileManager.createDirectory(at: photosDir, withIntermediateDirectories: true)
        }

        return photosDir
    }

    private init() {
        loadBatches()
    }

    // MARK: - Batch Management

    func startNewBatch() {
        let batch = PhotoBatch()
        currentBatch = batch
        batches.insert(batch, at: 0)
        saveBatches()
    }

    func addPhotoToCurrentBatch(_ image: UIImage) {
        guard var batch = currentBatch else { return }

        // Compress and save image
        guard let compressedImage = imageCompressionService.compressImage(image),
              let imageData = compressedImage.jpegData(compressionQuality: AppConfig.default.compressionQuality) else {
            print("Failed to compress image")
            return
        }

        // Save to local storage
        let photoID = UUID()
        let photoURL = photosDirectory.appendingPathComponent("\(photoID.uuidString).jpg")

        do {
            try imageData.write(to: photoURL)

            let photo = Photo(
                id: photoID,
                localPath: photoURL.path,
                compressionQuality: AppConfig.default.compressionQuality
            )

            batch.addPhoto(photo)

            // Update current batch
            if let index = batches.firstIndex(where: { $0.id == batch.id }) {
                batches[index] = batch
                currentBatch = batch
                saveBatches()
            }

        } catch {
            print("Failed to save photo: \(error.localizedDescription)")
        }
    }

    func completeBatch() {
        guard var batch = currentBatch else { return }

        batch.complete()

        if let index = batches.firstIndex(where: { $0.id == batch.id }) {
            batches[index] = batch
        }

        currentBatch = nil
        saveBatches()
    }

    func approveBatch(_ batchID: UUID) {
        guard let index = batches.firstIndex(where: { $0.id == batchID }) else { return }

        batches[index].approve()
        saveBatches()
    }

    func rejectBatch(_ batchID: UUID) {
        guard let index = batches.firstIndex(where: { $0.id == batchID }) else { return }

        batches[index].reject()

        // Delete photos from storage
        let batch = batches[index]
        for photo in batch.photos {
            try? fileManager.removeItem(atPath: photo.localPath)
        }

        saveBatches()
    }

    func deleteBatch(_ batchID: UUID) {
        guard let index = batches.firstIndex(where: { $0.id == batchID }) else { return }

        let batch = batches[index]

        // Delete all photos
        for photo in batch.photos {
            try? fileManager.removeItem(atPath: photo.localPath)
        }

        batches.remove(at: index)
        saveBatches()
    }

    func loadImage(from photo: Photo) -> UIImage? {
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: photo.localPath)),
              let image = UIImage(data: data) else {
            return nil
        }
        return image
    }

    // MARK: - Persistence

    private func saveBatches() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(batches)
            try data.write(to: batchesURL)
        } catch {
            print("Failed to save batches: \(error.localizedDescription)")
        }
    }

    private func loadBatches() {
        guard fileManager.fileExists(atPath: batchesURL.path),
              let data = try? Data(contentsOf: batchesURL) else {
            batches = []
            return
        }

        do {
            let decoder = JSONDecoder()
            batches = try decoder.decode([PhotoBatch].self, from: data)
        } catch {
            print("Failed to load batches: \(error.localizedDescription)")
            batches = []
        }
    }
}
