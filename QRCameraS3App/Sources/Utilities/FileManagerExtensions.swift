//
//  FileManagerExtensions.swift
//  QRCameraS3App
//
//  Utility extensions for FileManager
//

import Foundation

extension FileManager {
    func sizeOfDirectory(at url: URL) -> Int64? {
        guard let enumerator = self.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey]) else {
            return nil
        }

        var totalSize: Int64 = 0

        for case let fileURL as URL in enumerator {
            guard let resourceValues = try? fileURL.resourceValues(forKeys: [.fileSizeKey]),
                  let fileSize = resourceValues.fileSize else {
                continue
            }

            totalSize += Int64(fileSize)
        }

        return totalSize
    }

    func clearTemporaryDirectory() {
        let tmpDirectory = temporaryDirectory
        do {
            let tmpDirectoryContents = try contentsOfDirectory(atPath: tmpDirectory.path)
            try tmpDirectoryContents.forEach { file in
                let fileURL = tmpDirectory.appendingPathComponent(file)
                try removeItem(at: fileURL)
            }
        } catch {
            print("Could not clear temporary directory: \(error)")
        }
    }
}
