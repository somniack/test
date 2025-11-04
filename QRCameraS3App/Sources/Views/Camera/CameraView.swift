//
//  CameraView.swift
//  QRCameraS3App
//
//  Main camera view with QR detection and interval capture
//

import SwiftUI

struct CameraView: View {
    @StateObject private var cameraService = CameraService()
    @StateObject private var qrService = QRCodeDetectionService()
    @EnvironmentObject var photoManager: PhotoBatchManager

    @State private var isCapturing = false
    @State private var isPaused = false
    @State private var photoCount = 0
    @State private var showError = false
    @State private var errorMessage = ""

    private let captureInterval = AppConfig.default.captureIntervalSeconds

    var body: some View {
        NavigationView {
            ZStack {
                // Camera Preview
                CameraPreviewView(cameraService: cameraService)
                    .ignoresSafeArea()

                // Overlay UI
                VStack {
                    // Top Status Bar
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            if isCapturing {
                                HStack(spacing: 8) {
                                    Circle()
                                        .fill(isPaused ? Color.orange : Color.red)
                                        .frame(width: 12, height: 12)

                                    Text(isPaused ? "PAUSED" : "CAPTURING")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(.white)
                                }
                            }

                            if qrService.isQRCodeDetected {
                                HStack(spacing: 4) {
                                    Image(systemName: "qrcode")
                                    Text("QR Code Detected")
                                        .font(.caption2)
                                }
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.green.opacity(0.8))
                                .cornerRadius(8)
                            }

                            Text("\(photoCount) photos")
                                .font(.caption)
                                .foregroundColor(.white)
                        }
                        .padding()
                        .background(Color.black.opacity(0.6))
                        .cornerRadius(12)

                        Spacer()
                    }
                    .padding()

                    Spacer()

                    // Bottom Controls
                    VStack(spacing: 16) {
                        // Capture Button
                        Button(action: toggleCapture) {
                            ZStack {
                                Circle()
                                    .fill(Color.white.opacity(0.3))
                                    .frame(width: 80, height: 80)

                                Circle()
                                    .fill(isCapturing ? Color.red : Color.white)
                                    .frame(width: 64, height: 64)

                                if isCapturing {
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(Color.white)
                                        .frame(width: 24, height: 24)
                                }
                            }
                        }

                        Text(isCapturing ? "Stop Capture" : "Start Capture")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.black.opacity(0.6))
                            .cornerRadius(20)
                    }
                    .padding(.bottom, 40)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Camera")
                        .font(.headline)
                        .foregroundColor(.white)
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
            .onAppear {
                setupCamera()
            }
            .onDisappear {
                stopCapture()
            }
        }
    }

    private func setupCamera() {
        guard cameraService.isAuthorized else {
            errorMessage = "Camera access not authorized"
            showError = true
            return
        }

        do {
            try cameraService.setupSession()
            try qrService.setupSession(existingSession: cameraService.session)

            cameraService.startSession()

            // Setup QR detection callbacks
            qrService.startDetection(
                onDetected: { qrCode in
                    handleQRCodeDetected(qrCode)
                },
                onLost: {
                    handleQRCodeLost()
                }
            )
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    private func toggleCapture() {
        if isCapturing {
            stopCapture()
        } else {
            startCapture()
        }
    }

    private func startCapture() {
        // Start new batch
        photoManager.startNewBatch()
        photoCount = 0
        isCapturing = true
        isPaused = false

        // Start interval capture
        cameraService.startIntervalCapture(interval: captureInterval) { image in
            if !isPaused {
                photoManager.addPhotoToCurrentBatch(image)
                photoCount += 1
            }
        }
    }

    private func stopCapture() {
        isCapturing = false
        isPaused = false
        cameraService.stopIntervalCapture()

        // Complete the batch
        if photoCount > 0 {
            photoManager.completeBatch()
        }
    }

    private func handleQRCodeDetected(_ qrCode: String) {
        if isCapturing {
            isPaused = true
            print("QR Code detected: \(qrCode)")
        }
    }

    private func handleQRCodeLost() {
        if isCapturing && isPaused {
            isPaused = false
            print("QR Code lost - resuming capture")
        }
    }
}
