# QR Camera S3 App

A sophisticated iOS application built with Swift and SwiftUI that captures photos at intervals, groups them by QR code detection, and uploads approved batches to Amazon S3.

## Features

- **Interval Photo Capture**: Automatically captures photos at configurable intervals
- **QR Code Detection**: Real-time QR code detection to trigger batch grouping
- **Smart Batch Management**: Automatically pauses capture for 5 seconds when QR code is detected, then resumes when QR code is no longer visible
- **Local Gallery**: Store and preview photo batches locally before uploading
- **Batch Approval System**: Review and approve/reject batches before upload
- **High-Quality Image Compression**: Maintains image quality while reducing file size
- **S3 Integration**: Seamless upload to Amazon S3 with progress tracking
- **AWS Cognito Authentication**: Secure user authentication and authorization
- **Clean UI**: Intuitive interface with tab-based navigation

## Architecture

### Project Structure

```
QRCameraS3App/
├── Sources/
│   ├── App/
│   │   ├── QRCameraS3App.swift      # Main app entry point
│   │   └── ContentView.swift        # Root view with navigation
│   ├── Models/
│   │   ├── Photo.swift              # Photo data model
│   │   ├── PhotoBatch.swift         # Batch data model
│   │   └── AppConfig.swift          # Configuration model
│   ├── Services/
│   │   ├── AuthenticationService.swift      # Cognito authentication
│   │   ├── CameraService.swift              # Camera capture logic
│   │   ├── QRCodeDetectionService.swift     # QR code detection
│   │   ├── PhotoBatchManager.swift          # Batch management
│   │   ├── ImageCompressionService.swift    # Image compression
│   │   └── S3UploadService.swift            # S3 upload logic
│   ├── Views/
│   │   ├── Authentication/
│   │   │   ├── LoginView.swift
│   │   │   ├── SignUpView.swift
│   │   │   ├── ConfirmationView.swift
│   │   │   └── ProfileView.swift
│   │   ├── Camera/
│   │   │   ├── CameraView.swift
│   │   │   └── CameraPreviewView.swift
│   │   └── Gallery/
│   │       ├── GalleryView.swift
│   │       └── BatchDetailView.swift
│   └── Utilities/
│       └── FileManagerExtensions.swift
├── Resources/
│   ├── Info.plist
│   └── AWSConfiguration.json
└── Tests/
```

### Key Components

#### 1. Camera Service
- Manages AVCaptureSession for photo capture
- Implements interval-based automatic capture
- High-resolution photo capture with quality prioritization

#### 2. QR Code Detection Service
- Real-time QR code detection using Vision framework
- Automatic pause/resume on QR code visibility
- 5-second pause duration when QR code is detected

#### 3. Photo Batch Manager
- Local storage of photos and batches
- JSON-based persistence
- Batch lifecycle management (capturing → pending → approved/rejected → uploaded)

#### 4. Image Compression Service
- Maintains high quality while reducing file size
- Configurable max resolution (default: 2048px)
- Configurable compression quality (default: 0.8)

#### 5. S3 Upload Service
- Batch upload to Amazon S3
- Progress tracking
- Metadata upload with batch information

## Requirements

- iOS 16.0+
- Xcode 14.0+
- Swift 5.9+
- AWS Account with:
  - Cognito User Pool
  - Cognito Identity Pool
  - S3 Bucket

## Setup Instructions

### 1. AWS Configuration

#### Create Cognito User Pool
1. Go to AWS Console → Cognito
2. Create a new User Pool
3. Configure sign-in options (username, email)
4. Create an app client (note the Client ID)
5. Note the User Pool ID

#### Create Cognito Identity Pool
1. Go to AWS Console → Cognito → Identity Pools
2. Create a new Identity Pool
3. Enable access to unauthenticated identities if needed
4. Configure authentication providers (add your User Pool)
5. Note the Identity Pool ID

#### Create S3 Bucket
1. Go to AWS Console → S3
2. Create a new bucket
3. Configure bucket permissions for your Cognito Identity Pool
4. Add CORS configuration if needed:

```json
[
    {
        "AllowedHeaders": ["*"],
        "AllowedMethods": ["GET", "PUT", "POST", "DELETE"],
        "AllowedOrigins": ["*"],
        "ExposeHeaders": ["ETag"]
    }
]
```

5. Update IAM role for authenticated users to allow S3 access:

```json
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "s3:PutObject",
                "s3:GetObject",
                "s3:DeleteObject"
            ],
            "Resource": "arn:aws:s3:::YOUR_BUCKET_NAME/*"
        }
    ]
}
```

### 2. Configure the App

Edit `QRCameraS3App/Sources/Models/AppConfig.swift`:

```swift
static let `default` = AppConfig(
    cognitoUserPoolId: "YOUR_USER_POOL_ID",        // e.g., us-east-1_XXXXXXXXX
    cognitoClientId: "YOUR_CLIENT_ID",             // e.g., 1234567890abcdef
    cognitoIdentityPoolId: "YOUR_IDENTITY_POOL_ID", // e.g., us-east-1:xxxx-xxxx-xxxx
    awsRegion: "us-east-1",                        // Your AWS region
    s3BucketName: "YOUR_S3_BUCKET_NAME",           // Your S3 bucket name
    captureIntervalSeconds: 2.0,                   // Interval between captures
    qrCodePauseDuration: 5.0,                      // Pause duration when QR detected
    compressionQuality: 0.8,                       // JPEG compression quality
    maxPhotoResolution: 2048                       // Max photo dimension
)
```

### 3. Build and Run

#### Using Xcode

1. Open the project in Xcode:
   ```bash
   open QRCameraS3App.xcodeproj
   ```

2. Select a target device or simulator

3. Build and run (⌘R)

#### Using Swift Package Manager

```bash
swift build
```

## Usage

### 1. Sign Up / Login
- Launch the app
- Create a new account or login with existing credentials
- Verify your email with the confirmation code

### 2. Capture Photos
- Navigate to the "Camera" tab
- Tap "Start Capture" to begin interval capture
- Point camera at a QR code to trigger a pause
- Capture automatically resumes 5 seconds after QR code is no longer visible
- Tap "Stop Capture" to end the session

### 3. Review Batches
- Navigate to the "Gallery" tab
- View all captured batches
- Tap a batch to see all photos
- Review photos and either:
  - **Approve**: Marks batch for upload
  - **Reject**: Deletes batch and all photos

### 4. Upload to S3
- After approving a batch, tap "Upload to S3"
- Monitor upload progress
- Uploaded batches are organized by batch ID in S3

### 5. Manage Profile
- Navigate to the "Profile" tab
- View account information
- Sign out

## Configuration Options

### Camera Settings (in AppConfig.swift)

| Setting | Default | Description |
|---------|---------|-------------|
| `captureIntervalSeconds` | 2.0 | Time between automatic captures |
| `qrCodePauseDuration` | 5.0 | Pause duration after QR detection |
| `compressionQuality` | 0.8 | JPEG compression (0.0-1.0) |
| `maxPhotoResolution` | 2048 | Maximum image dimension |

### Batch Statuses

- **Capturing**: Currently taking photos
- **Paused**: QR code detected, waiting to resume
- **Pending Approval**: Capture complete, awaiting review
- **Approved**: Ready for upload
- **Uploaded**: Successfully uploaded to S3
- **Rejected**: Deleted by user

## S3 Storage Structure

```
s3://YOUR_BUCKET_NAME/
└── batches/
    └── {batch-uuid}/
        ├── {photo-uuid-1}.jpg
        ├── {photo-uuid-2}.jpg
        ├── {photo-uuid-3}.jpg
        └── metadata.json
```

### Metadata Format

```json
{
    "batchId": "uuid",
    "startTime": "ISO8601 timestamp",
    "endTime": "ISO8601 timestamp",
    "photoCount": 10,
    "qrCodeDetectedAt": "ISO8601 timestamp"
}
```

## Permissions

The app requires the following permissions:

- **Camera**: To capture photos
- **Photo Library**: To save and access photos locally

These are configured in `Info.plist`:
- `NSCameraUsageDescription`
- `NSPhotoLibraryUsageDescription`
- `NSPhotoLibraryAddUsageDescription`

## Dependencies

- **AWS SDK for iOS**: 2.33.0+
  - AWSCore
  - AWSCognitoIdentityProvider
  - AWSS3

## Troubleshooting

### Camera Not Working
- Check camera permissions in Settings → Privacy → Camera
- Ensure device has a camera (not supported on simulator for real capture)

### Authentication Fails
- Verify Cognito User Pool ID and Client ID are correct
- Check AWS region matches your User Pool region
- Ensure network connectivity

### Upload Fails
- Verify S3 bucket name and region
- Check IAM permissions for authenticated Cognito users
- Ensure bucket CORS is configured correctly

### QR Detection Not Working
- Ensure adequate lighting
- Hold camera steady and close to QR code
- Verify QR code is valid and readable

## Development

### Adding New Features

1. **Add Model**: Create in `Models/`
2. **Add Service**: Create in `Services/`
3. **Add View**: Create in `Views/`
4. **Update Navigation**: Modify `ContentView.swift`

### Testing

Run tests:
```bash
swift test
```

### Building for Release

1. Update version in `Info.plist`
2. Archive in Xcode (Product → Archive)
3. Distribute to App Store or TestFlight

## Security Notes

- Never commit `AWSConfiguration.json` with real credentials
- Use environment variables or secure configuration management
- Enable MFA for Cognito User Pool
- Use least-privilege IAM policies
- Enable S3 bucket encryption
- Review and restrict S3 bucket policies

## Performance Considerations

- Photos are compressed before storage to save space
- Batch uploads happen asynchronously
- Local storage is cleaned when batches are rejected
- Consider implementing photo cleanup for uploaded batches

## Future Enhancements

- [ ] Photo editing before upload
- [ ] Multiple QR code support
- [ ] Cloud-based batch sharing
- [ ] Analytics and reporting
- [ ] Offline mode with sync
- [ ] Batch tagging and search
- [ ] Export to other cloud services

## License

This project is provided as-is for demonstration purposes.

## Support

For issues or questions, please open an issue in the repository.

---

Built with ❤️ using Swift, SwiftUI, and AWS
