//
//  AuthenticationService.swift
//  QRCameraS3App
//
//  Service for handling AWS Cognito authentication
//

import Foundation
import Combine
import AWSCognitoIdentityProvider
import AWSCore

class AuthenticationService: ObservableObject {
    static let shared = AuthenticationService()

    @Published var isAuthenticated = false
    @Published var currentUser: String?
    @Published var errorMessage: String?

    private var userPool: AWSCognitoIdentityUserPool?
    private var user: AWSCognitoIdentityUser?

    private init() {
        configureAWS()
    }

    private func configureAWS() {
        let config = AppConfig.default

        // Configure AWS service
        let serviceConfiguration = AWSServiceConfiguration(
            region: .USEast1,
            credentialsProvider: nil
        )
        AWSServiceManager.default().defaultServiceConfiguration = serviceConfiguration

        // Configure Cognito User Pool
        let poolConfiguration = AWSCognitoIdentityUserPoolConfiguration(
            clientId: config.cognitoClientId,
            clientSecret: nil,
            poolId: config.cognitoUserPoolId
        )

        AWSCognitoIdentityUserPool.register(
            with: serviceConfiguration,
            userPoolConfiguration: poolConfiguration,
            forKey: "UserPool"
        )

        userPool = AWSCognitoIdentityUserPool(forKey: "UserPool")
    }

    func checkAuthenticationStatus() {
        if let user = userPool?.currentUser() {
            self.user = user
            user.getSession().continueWith { [weak self] (task) -> Any? in
                DispatchQueue.main.async {
                    if let session = task.result, session.isValid {
                        self?.isAuthenticated = true
                        self?.currentUser = user.username
                    } else {
                        self?.isAuthenticated = false
                    }
                }
                return nil
            }
        } else {
            isAuthenticated = false
        }
    }

    func signIn(username: String, password: String, completion: @escaping (Bool, String?) -> Void) {
        guard let userPool = userPool else {
            completion(false, "User pool not configured")
            return
        }

        let user = userPool.getUser(username)
        self.user = user

        user.getSession(username, password: password, validationData: nil).continueWith { [weak self] (task) -> Any? in
            DispatchQueue.main.async {
                if let error = task.error {
                    let errorMessage = (error as NSError).userInfo["message"] as? String ?? error.localizedDescription
                    self?.errorMessage = errorMessage
                    completion(false, errorMessage)
                } else if let session = task.result, session.isValid {
                    self?.isAuthenticated = true
                    self?.currentUser = username
                    self?.errorMessage = nil
                    completion(true, nil)
                } else {
                    completion(false, "Authentication failed")
                }
            }
            return nil
        }
    }

    func signUp(username: String, password: String, email: String, completion: @escaping (Bool, String?) -> Void) {
        guard let userPool = userPool else {
            completion(false, "User pool not configured")
            return
        }

        let emailAttribute = AWSCognitoIdentityUserAttributeType()
        emailAttribute?.name = "email"
        emailAttribute?.value = email

        userPool.signUp(username, password: password, userAttributes: [emailAttribute!], validationData: nil).continueWith { (task) -> Any? in
            DispatchQueue.main.async {
                if let error = task.error {
                    let errorMessage = (error as NSError).userInfo["message"] as? String ?? error.localizedDescription
                    completion(false, errorMessage)
                } else {
                    completion(true, nil)
                }
            }
            return nil
        }
    }

    func confirmSignUp(username: String, confirmationCode: String, completion: @escaping (Bool, String?) -> Void) {
        guard let userPool = userPool else {
            completion(false, "User pool not configured")
            return
        }

        let user = userPool.getUser(username)
        user.confirmSignUp(confirmationCode, forceAliasCreation: true).continueWith { (task) -> Any? in
            DispatchQueue.main.async {
                if let error = task.error {
                    let errorMessage = (error as NSError).userInfo["message"] as? String ?? error.localizedDescription
                    completion(false, errorMessage)
                } else {
                    completion(true, nil)
                }
            }
            return nil
        }
    }

    func signOut() {
        user?.signOut()
        isAuthenticated = false
        currentUser = nil
    }
}
