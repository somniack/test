//
//  BatchDetailView.swift
//  QRCameraS3App
//
//  Detailed view of a photo batch with approval controls
//

import SwiftUI

struct BatchDetailView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var photoManager: PhotoBatchManager

    let batch: PhotoBatch

    @State private var isUploading = false
    @State private var showDeleteConfirmation = false
    @State private var uploadError: String?

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Batch Info
                    batchInfoSection

                    // Photo Grid
                    photoGridSection

                    // Actions
                    if batch.status == .pendingApproval {
                        actionButtonsSection
                    } else if batch.status == .approved {
                        uploadSection
                    }
                }
                .padding()
            }
            .navigationTitle("Batch Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .alert("Delete Batch", isPresented: $showDeleteConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    photoManager.deleteBatch(batch.id)
                    dismiss()
                }
            } message: {
                Text("Are you sure you want to delete this batch? This action cannot be undone.")
            }
        }
    }

    private var batchInfoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Captured")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text(formatDate(batch.startTime))
                        .font(.subheadline)
                        .fontWeight(.medium)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("Photos")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text("\(batch.photoCount)")
                        .font(.title2)
                        .fontWeight(.bold)
                }
            }

            Divider()

            HStack {
                Label("Status", systemImage: "info.circle")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Text(statusText)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(statusColor)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }

    private var photoGridSection: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(batch.photos) { photo in
                if let image = photoManager.loadImage(from: photo) {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(height: 120)
                        .clipped()
                        .cornerRadius(8)
                } else {
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: 120)
                        .cornerRadius(8)
                }
            }
        }
    }

    private var actionButtonsSection: some View {
        VStack(spacing: 12) {
            Button(action: approveBatch) {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                    Text("Approve & Upload")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.green)
                .foregroundColor(.white)
                .cornerRadius(12)
            }

            Button(action: rejectBatch) {
                HStack {
                    Image(systemName: "xmark.circle.fill")
                    Text("Reject")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.red)
                .foregroundColor(.white)
                .cornerRadius(12)
            }

            Button(action: { showDeleteConfirmation = true }) {
                Text("Delete Batch")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    private var uploadSection: some View {
        VStack(spacing: 12) {
            if isUploading {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle())
                Text("Uploading to S3...")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else if batch.status == .uploaded {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("Uploaded Successfully")
                        .fontWeight(.semibold)
                }
                .padding()
                .background(Color.green.opacity(0.1))
                .cornerRadius(12)
            } else {
                Button(action: uploadBatch) {
                    HStack {
                        Image(systemName: "icloud.and.arrow.up.fill")
                        Text("Upload to S3")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
            }

            if let error = uploadError {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding()
            }
        }
    }

    private var statusText: String {
        switch batch.status {
        case .capturing: return "Capturing"
        case .paused: return "Paused"
        case .pendingApproval: return "Pending Review"
        case .approved: return "Approved"
        case .uploaded: return "Uploaded"
        case .rejected: return "Rejected"
        }
    }

    private var statusColor: Color {
        switch batch.status {
        case .capturing: return .blue
        case .paused: return .orange
        case .pendingApproval: return .purple
        case .approved: return .green
        case .uploaded: return .gray
        case .rejected: return .red
        }
    }

    private func approveBatch() {
        photoManager.approveBatch(batch.id)
        uploadBatch()
    }

    private func rejectBatch() {
        photoManager.rejectBatch(batch.id)
        dismiss()
    }

    private func uploadBatch() {
        isUploading = true
        uploadError = nil

        S3UploadService.shared.uploadBatch(batch) { success, error in
            isUploading = false

            if success {
                photoManager.batches.first(where: { $0.id == batch.id })?.markAsUploaded()

                // Upload metadata
                S3UploadService.shared.uploadMetadata(for: batch) { metadataSuccess, metadataError in
                    if !metadataSuccess {
                        print("Metadata upload failed: \(metadataError?.localizedDescription ?? "Unknown error")")
                    }
                }
            } else {
                uploadError = error?.localizedDescription ?? "Upload failed"
            }
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
