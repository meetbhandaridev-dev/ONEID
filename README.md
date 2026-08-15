# ONEID — One Family. One Identity. Everything Secure.

ONEID is a state-of-the-art, secure digital vault and family identity synchronization application. It is designed to safeguard sensitive personal documents (like national identity cards, certificates, and licenses) under a zero-knowledge architecture, while enabling real-time secure sharing within a verified family group ("Family Ring").

---

## 🌟 Key Features

### 🔒 Hardened Mobile Security
*   **Root & Jailbreak Detection:** Real-time device environment checks to prevent running on compromised or vulnerable devices.
*   **Anti-Tampering Binary Verification:** Checks the release signature (SHA-256) of the running binary against an expected fingerprint to reject modified or repacked apps.
*   **Screenshot & Recording Protection:** Integrated `FLAG_SECURE` window protection on Android to block screen captures or recordings of private vault data.
*   **Biometric & PIN Lock:** Dual-layer access protection using biometric scanning (Fingerprint/Face ID via `local_auth`) and a secure local PIN screen.

### 📁 Zero-Knowledge Document Vault
*   **Encrypted Local Database:** Stores document metadata in a local `Hive` database encrypted with an AES key generated dynamically and protected inside `FlutterSecureStorage`.
*   **Multi-Cloud Storage Engine:**
    *   **Firebase Storage:** Handles uploads with automatic image compression (JPEG 75% quality target) and strict size validation (PDFs capped at 3MB).
    *   **Backblaze B2 (S3-Compatible):** Utilizes Backblaze B2 via a MinIO S3 client for private cloud storage.
*   **Presigned Secure Access:** Generates temporary, time-expiring presigned download URLs for documents to prevent unauthorized direct hotlinking.
*   **Smart Document Scanner:** Integrates Google ML Kit Document Scanner and Text Recognition (OCR) to automatically scan, crop, and read text inputs via the device's camera.
*   **Expiration Alerts:** Scans document validity dates periodically to trigger local notification reminders 30 days before document expiration.

### 👨‍👩‍👧‍👦 Family Ring Synchronization
*   **Unified Shared Ring:** Securely link vault directories with trusted family members by sending digital invitation requests.
*   **Real-time Invitation Flow:** Interactive, secure request-acceptance model that synchronizes the status of the vault connection in real-time.
*   **Background listener:** Listens to acceptances in the background to automatically upgrade connections to "Fully Secured" states once invitations are approved.

### ⚡ Express Real-Time Notifications Server
*   **Express Backend:** A 24/7 Node.js backend hosted on Render, serving as the notifications hub.
*   **Live Firestore Listener:** Listens directly to the `invitations` collection in Cloud Firestore in real-time.
*   **Push Notifications (FCM v1):** Instantly triggers and delivers Firebase Cloud Messaging push notifications to target devices when a new family link request is detected.

---

## 🏗️ Architecture & Folder Structure

ONEID uses a **Feature-First Clean Architecture** with **Riverpod** for robust state management. This ensures low coupling, clear boundaries, and high testability.

```
lib/
├── main.dart                 # App initialization, security checks & Firebase bootstrap
├── app/
│   ├── app.dart              # Root MaterialApp configuration (themes & router integration)
│   ├── router/               # Centralized routing definitions (GoRouter)
│   └── theme/                # Global light and dark styling configurations
├── core/
│   ├── constants/            # Asset keys and static constants
│   ├── providers/            # Shared cross-feature providers
│   ├── services/             # Biometrics and Push Notification services
│   ├── utils/                # Helper utilities (formatters, validators)
│   └── widgets/              # Reusable common UI components
└── features/                 # Modular application features
    ├── auth/                 # OTP verification, login, and PIN setup/lockscreens
    ├── documents/            # Vault UI, Local Hive (AES), Remote B2 & Firebase Storage
    ├── family/               # Family Ring invitation UI & real-time sync listeners
    ├── home/                 # Main dashboard, quick actions, and recent activity
    ├── notifications/        # History of alerts and incoming requests
    ├── onboarding/           # Interactive introductory slides for new users
    ├── profile/              # User profile details and settings
    ├── scanner/              # Google ML Kit OCR scanner views
    ├── settings/             # Advanced settings, privacy, and security controls
    └── splash/               # Animated startup transition screen
```

---

## 🛠️ Technology Stack

| Component | Technology |
| :--- | :--- |
| **Frontend Framework** | Flutter (Dart SDK `^3.12.2`) |
| **State Management** | Flutter Riverpod (`^3.4.2`) |
| **Database (Local)** | Hive (`^2.2.3`) & Flutter Secure Storage (`^10.3.1`) |
| **Database (Cloud)** | Google Cloud Firestore |
| **Authentication** | Firebase Authentication (Phone Auth) |
| **Storage (Object)** | Firebase Storage & Backblaze B2 (using MinIO client SDK) |
| **Machine Learning** | Google ML Kit (Text Recognition & Document Scanner) |
| **Backend API** | Node.js, Express, Firebase Admin SDK |
| **Notifications** | Firebase Messaging (FCM v1) & Flutter Local Notifications |

---

## ⚙️ Configuration & Setup

### 📱 Flutter App Environment Configuration
Create a `.env` file in the root of the project:
```env
B2_ENDPOINT=s3.us-east-005.backblazeb2.com
B2_ACCESS_KEY=your_b2_access_key
B2_SECRET_KEY=your_b2_secret_key
B2_BUCKET_NAME=your_bucket_name
```

Ensure you have added your `google-services.json` (Android) and `GoogleService-Info.plist` (iOS) in the respective platform configuration directories.

### 🌐 Backend Notification Server Configuration
Located in `backend/functions/`:
1. Run `npm install` to install dependencies (`firebase-admin`, `express`).
2. Provide your Firebase service account credentials via the `SERVICE_ACCOUNT_JSON` environment variable (e.g. on Render) or set up default credentials locally.
3. Start the Express server:
   ```bash
   node index.js
   ```
