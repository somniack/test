//
//  ImageCompressionService.swift
//  QRCameraS3App
//
//  Service for compressing images while maintaining high quality
//

import Foundation
import UIKit

class ImageCompressionService {
    static let shared = ImageCompressionService()

    private let config = AppConfig.default

    private init() {}

    func compressImage(_ image: UIImage) -> UIImage? {
        let maxResolution = CGFloat(config.maxPhotoResolution)

        // Resize if needed while maintaining aspect ratio
        let resizedImage = resizeImage(image, maxResolution: maxResolution)

        return resizedImage
    }

    private func resizeImage(_ image: UIImage, maxResolution: CGFloat) -> UIImage? {
        let size = image.size
        let ratio = size.width / size.height

        var newSize: CGSize
        if size.width > size.height {
            // Landscape
            if size.width > maxResolution {
                newSize = CGSize(width: maxResolution, height: maxResolution / ratio)
            } else {
                return image
            }
        } else {
            // Portrait or square
            if size.height > maxResolution {
                newSize = CGSize(width: maxResolution * ratio, height: maxResolution)
            } else {
                return image
            }
        }

        // Use high-quality rendering
        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
        defer { UIGraphicsEndImageContext() }

        image.draw(in: CGRect(origin: .zero, size: newSize))
        return UIGraphicsGetImageFromCurrentImageContext()
    }

    func estimateCompressedSize(_ image: UIImage) -> Int? {
        guard let data = image.jpegData(compressionQuality: config.compressionQuality) else {
            return nil
        }
        return data.count
    }
}
