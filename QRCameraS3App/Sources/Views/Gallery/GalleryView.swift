//
//  GalleryView.swift
//  QRCameraS3App
//
//  Gallery view for managing photo batches
//

import SwiftUI

struct GalleryView: View {
    @EnvironmentObject var photoManager: PhotoBatchManager
    @StateObject private var uploadService = S3UploadService.shared

    @State private var selectedBatch: PhotoBatch?
    @State private var showBatchDetail = false

    var body: some View {
        NavigationView {
            Group {
                if photoManager.batches.isEmpty {
                    emptyStateView
                } else {
                    batchListView
                }
            }
            .navigationTitle("Gallery")
            .sheet(isPresented: $showBatchDetail) {
                if let batch = selectedBatch {
                    BatchDetailView(batch: batch)
                }
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 60))
                .foregroundColor(.gray)

            Text("No Photo Batches")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Start capturing photos to see them here")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }

    private var batchListView: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(photoManager.batches) { batch in
                    BatchCardView(
                        batch: batch,
                        uploadProgress: uploadService.uploadProgress[batch.id]
                    )
                    .onTapGesture {
                        selectedBatch = batch
                        showBatchDetail = true
                    }
                }
            }
            .padding()
        }
    }
}

struct BatchCardView: View {
    let batch: PhotoBatch
    let uploadProgress: Double?

    @EnvironmentObject var photoManager: PhotoBatchManager

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(formatDate(batch.startTime))
                        .font(.headline)

                    Text("\(batch.photoCount) photos")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                statusBadge
            }

            // Thumbnail
            if let thumbnail = batch.thumbnailPhoto,
               let image = photoManager.loadImage(from: thumbnail) {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(height: 200)
                    .clipped()
                    .cornerRadius(8)
            } else {
                Rectangle()
                    .fill(Color.gray.opacity(0.2))
                    .frame(height: 200)
                    .cornerRadius(8)
                    .overlay {
                        Image(systemName: "photo")
                            .font(.largeTitle)
                            .foregroundColor(.gray)
                    }
            }

            // Upload Progress
            if let progress = uploadProgress {
                ProgressView(value: progress)
                    .progressViewStyle(LinearProgressViewStyle(tint: .blue))

                Text("Uploading: \(Int(progress * 100))%")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
    }

    @ViewBuilder
    private var statusBadge: some View {
        let (text, color) = statusInfo

        Text(text)
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundColor(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(color)
            .cornerRadius(12)
    }

    private var statusInfo: (String, Color) {
        switch batch.status {
        case .capturing:
            return ("Capturing", .blue)
        case .paused:
            return ("Paused", .orange)
        case .pendingApproval:
            return ("Review", .purple)
        case .approved:
            return ("Approved", .green)
        case .uploaded:
            return ("Uploaded", .gray)
        case .rejected:
            return ("Rejected", .red)
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
