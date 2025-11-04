//
//  QRCodeDetectionService.swift
//  QRCameraS3App
//
//  Service for detecting QR codes in real-time from camera feed
//

import Foundation
import AVFoundation
import Vision
import Combine

class QRCodeDetectionService: NSObject, ObservableObject {
    @Published var isQRCodeDetected = false
    @Published var detectedQRCode: String?

    private let session = AVCaptureSession()
    private var videoDeviceInput: AVCaptureDeviceInput?
    private let videoDataOutput = AVCaptureVideoDataOutput()
    private let videoDataOutputQueue = DispatchQueue(label: "VideoDataOutputQueue")

    private var qrDetectionTimer: Timer?
    private let qrPauseDuration: TimeInterval
    private var onQRCodeDetected: ((String) -> Void)?
    private var onQRCodeLost: (() -> Void)?

    init(qrPauseDuration: TimeInterval = 5.0) {
        self.qrPauseDuration = qrPauseDuration
        super.init()
    }

    func setupSession(existingSession: AVCaptureSession) throws {
        // Add video data output to existing session
        if existingSession.canAddOutput(videoDataOutput) {
            existingSession.addOutput(videoDataOutput)
            videoDataOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)]
            videoDataOutput.setSampleBufferDelegate(self, queue: videoDataOutputQueue)
        }
    }

    func startDetection(onDetected: @escaping (String) -> Void, onLost: @escaping () -> Void) {
        self.onQRCodeDetected = onDetected
        self.onQRCodeLost = onLost
    }

    func stopDetection() {
        onQRCodeDetected = nil
        onQRCodeLost = nil
        qrDetectionTimer?.invalidate()
        qrDetectionTimer = nil
    }

    private func handleQRCodeDetection(_ qrCode: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            if !self.isQRCodeDetected {
                self.isQRCodeDetected = true
                self.detectedQRCode = qrCode
                self.onQRCodeDetected?(qrCode)

                // Start timer to detect when QR code is lost
                self.startQRCodeLostTimer()
            }
        }
    }

    private func startQRCodeLostTimer() {
        qrDetectionTimer?.invalidate()

        qrDetectionTimer = Timer.scheduledTimer(withTimeInterval: qrPauseDuration, repeats: false) { [weak self] _ in
            guard let self = self else { return }

            DispatchQueue.main.async {
                self.isQRCodeDetected = false
                self.detectedQRCode = nil
                self.onQRCodeLost?()
            }
        }
    }
}

// MARK: - AVCaptureVideoDataOutputSampleBufferDelegate
extension QRCodeDetectionService: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            return
        }

        let request = VNDetectBarcodesRequest { [weak self] request, error in
            guard let results = request.results as? [VNBarcodeObservation],
                  let firstBarcode = results.first,
                  let payloadString = firstBarcode.payloadStringValue,
                  firstBarcode.symbology == .qr else {
                return
            }

            self?.handleQRCodeDetection(payloadString)
        }

        request.symbologies = [.qr]

        let requestHandler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, options: [:])

        do {
            try requestHandler.perform([request])
        } catch {
            print("QR Code detection error: \(error.localizedDescription)")
        }
    }
}
