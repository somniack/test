//
//  LoginView.swift
//  QRCameraS3App
//
//  Login view with AWS Cognito authentication
//

import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authService: AuthenticationService

    @State private var username = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var showSignUp = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemBackground)
                    .ignoresSafeArea()

                VStack(spacing: 24) {
                    Spacer()

                    // Logo/Title
                    VStack(spacing: 8) {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.blue)

                        Text("QR Camera S3")
                            .font(.largeTitle)
                            .fontWeight(.bold)

                        Text("Capture, Organize, Upload")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.bottom, 32)

                    // Login Form
                    VStack(spacing: 16) {
                        TextField("Username", text: $username)
                            .textFieldStyle(RoundedTextFieldStyle())
                            .textContentType(.username)
                            .autocapitalization(.none)

                        SecureField("Password", text: $password)
                            .textFieldStyle(RoundedTextFieldStyle())
                            .textContentType(.password)

                        if let errorMessage = errorMessage {
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundColor(.red)
                                .padding(.horizontal)
                        }

                        Button(action: login) {
                            if isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            } else {
                                Text("Sign In")
                                    .fontWeight(.semibold)
                            }
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(isLoading || username.isEmpty || password.isEmpty)
                    }
                    .padding(.horizontal, 32)

                    Spacer()

                    // Sign Up Link
                    Button(action: { showSignUp = true }) {
                        Text("Don't have an account? Sign Up")
                            .font(.subheadline)
                            .foregroundColor(.blue)
                    }
                    .padding(.bottom, 32)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showSignUp) {
                SignUpView()
            }
        }
    }

    private func login() {
        isLoading = true
        errorMessage = nil

        authService.signIn(username: username, password: password) { success, error in
            isLoading = false

            if !success {
                errorMessage = error ?? "Login failed"
            }
        }
    }
}

// MARK: - Custom Styles
struct RoundedTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity)
            .padding()
            .background(configuration.isPressed ? Color.blue.opacity(0.8) : Color.blue)
            .foregroundColor(.white)
            .cornerRadius(12)
    }
}
