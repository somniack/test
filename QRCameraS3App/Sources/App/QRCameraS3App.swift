//
//  QRCameraS3App.swift
//  QRCameraS3App
//
//  Main application entry point
//

import SwiftUI

@main
struct QRCameraS3App: App {
    @StateObject private var authService = AuthenticationService.shared
    @StateObject private var photoManager = PhotoBatchManager.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authService)
                .environmentObject(photoManager)
        }
    }
}
