//
//  CameraService.swift
//  QRCameraS3App
//
//  Service for managing camera capture with interval timer
//

import Foundation
import AVFoundation
import UIKit
import Combine

enum CameraServiceError: Error {
    case cameraUnavailable
    case captureSessionSetupFailed
    case photoCaptureFailed
}

class CameraService: NSObject, ObservableObject {
    @Published var isAuthorized = false
    @Published var isCapturing = false
    @Published var captureError: Error?

    let session = AVCaptureSession()
    private var videoDeviceInput: AVCaptureDeviceInput?
    private let photoOutput = AVCapturePhotoOutput()
    private var captureTimer: Timer?

    private let config = AppConfig.default
    private var photoCompletionHandlers: [Int64: (UIImage?) -> Void] = [:]

    var previewLayer: AVCaptureVideoPreviewLayer {
        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        return layer
    }

    override init() {
        super.init()
        checkAuthorization()
    }

    func checkAuthorization() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            isAuthorized = true
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    self?.isAuthorized = granted
                }
            }
        default:
            isAuthorized = false
        }
    }

    func setupSession() throws {
        guard !session.isRunning else { return }

        session.beginConfiguration()

        // Set session preset for high quality
        if session.canSetSessionPreset(.photo) {
            session.sessionPreset = .photo
        }

        // Setup video input
        guard let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            throw CameraServiceError.cameraUnavailable
        }

        let videoDeviceInput = try AVCaptureDeviceInput(device: videoDevice)

        if session.canAddInput(videoDeviceInput) {
            session.addInput(videoDeviceInput)
            self.videoDeviceInput = videoDeviceInput
        } else {
            throw CameraServiceError.captureSessionSetupFailed
        }

        // Setup photo output
        if session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
            photoOutput.isHighResolutionCaptureEnabled = true
            photoOutput.maxPhotoQualityPrioritization = .quality
        } else {
            throw CameraServiceError.captureSessionSetupFailed
        }

        session.commitConfiguration()
    }

    func startSession() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.session.startRunning()
        }
    }

    func stopSession() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.session.stopRunning()
        }
    }

    func startIntervalCapture(interval: TimeInterval, onCapture: @escaping (UIImage) -> Void) {
        guard !isCapturing else { return }

        isCapturing = true
        captureTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.capturePhoto(completion: { image in
                if let image = image {
                    onCapture(image)
                }
            })
        }
    }

    func stopIntervalCapture() {
        isCapturing = false
        captureTimer?.invalidate()
        captureTimer = nil
    }

    func capturePhoto(completion: @escaping (UIImage?) -> Void) {
        let settings = AVCapturePhotoSettings()

        // Enable high resolution capture
        settings.isHighResolutionPhotoEnabled = true

        // Set photo quality prioritization
        settings.photoQualityPrioritization = .quality

        let uniqueID = settings.uniqueID
        photoCompletionHandlers[uniqueID] = completion

        photoOutput.capturePhoto(with: settings, delegate: self)
    }

    deinit {
        stopIntervalCapture()
        stopSession()
    }
}

// MARK: - AVCapturePhotoCaptureDelegate
extension CameraService: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let uniqueID = photo.resolvedSettings.uniqueID
        guard let completionHandler = photoCompletionHandlers.removeValue(forKey: uniqueID) else {
            return
        }

        if let error = error {
            print("Photo capture error: \(error.localizedDescription)")
            completionHandler(nil)
            return
        }

        guard let imageData = photo.fileDataRepresentation(),
              let image = UIImage(data: imageData) else {
            completionHandler(nil)
            return
        }

        completionHandler(image)
    }
}
