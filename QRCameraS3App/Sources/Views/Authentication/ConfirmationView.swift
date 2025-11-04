//
//  ConfirmationView.swift
//  QRCameraS3App
//
//  Email confirmation view for new user verification
//

import SwiftUI

struct ConfirmationView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authService: AuthenticationService

    let username: String

    @State private var confirmationCode = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var isConfirmed = false

    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                Spacer()

                // Icon
                Image(systemName: "envelope.badge.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.blue)
                    .padding(.bottom, 16)

                // Instructions
                VStack(spacing: 8) {
                    Text("Verify Your Email")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("Enter the confirmation code sent to your email")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
                .padding(.bottom, 32)

                // Code Input
                VStack(spacing: 16) {
                    TextField("Confirmation Code", text: $confirmationCode)
                        .textFieldStyle(RoundedTextFieldStyle())
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.center)
                        .font(.title3)

                    if let errorMessage = errorMessage {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundColor(.red)
                    }

                    Button(action: confirm) {
                        if isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Text("Confirm")
                                .fontWeight(.semibold)
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(isLoading || confirmationCode.isEmpty)
                }
                .padding(.horizontal, 32)

                Spacer()

                if isConfirmed {
                    Text("Email confirmed! You can now sign in.")
                        .font(.subheadline)
                        .foregroundColor(.green)
                        .padding()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func confirm() {
        isLoading = true
        errorMessage = nil

        authService.confirmSignUp(username: username, confirmationCode: confirmationCode) { success, error in
            isLoading = false

            if success {
                isConfirmed = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    dismiss()
                }
            } else {
                errorMessage = error ?? "Confirmation failed"
            }
        }
    }
}
