//
//  ProfileView.swift
//  QRCameraS3App
//
//  User profile and settings view
//

import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var authService: AuthenticationService

    var body: some View {
        NavigationView {
            List {
                Section {
                    HStack {
                        Image(systemName: "person.circle.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.blue)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(authService.currentUser ?? "User")
                                .font(.headline)

                            Text("Signed In")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.leading, 8)
                    }
                    .padding(.vertical, 8)
                }

                Section("Settings") {
                    NavigationLink(destination: Text("Camera Settings")) {
                        Label("Camera Settings", systemImage: "camera")
                    }

                    NavigationLink(destination: Text("Storage Settings")) {
                        Label("Storage Settings", systemImage: "externaldrive")
                    }

                    NavigationLink(destination: Text("AWS Configuration")) {
                        Label("AWS Configuration", systemImage: "cloud")
                    }
                }

                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                }

                Section {
                    Button(action: {
                        authService.signOut()
                    }) {
                        HStack {
                            Spacer()
                            Text("Sign Out")
                                .foregroundColor(.red)
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("Profile")
        }
    }
}
