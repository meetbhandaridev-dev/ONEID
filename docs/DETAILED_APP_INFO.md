# ONEID - Exhaustive Application Specifications & Details
This document contains comprehensive information about **ONEID**, its features, modules, security mechanisms, architecture, and technology stack. Use this reference to prompt ChatGPT or other slide generation tools.

---

## 1. Executive Summary & Identity
*   **Application Name:** ONEID
*   **Core Concept:** A state-of-the-art secure digital identity wallet and document locker. It enables individuals to upload, organize, verify, and share vital credentials (such as national IDs, passports, academic degrees, and medical records) under a robust, zero-compromise security environment.
*   **Tagline:** *ONE FAMILY. ONE IDENTITY. ONEID*

---

## 2. Problem Statement (The "Why")
Modern digital document management is plagued by major security and privacy vulnerabilities:
1.  **Vulnerability to Spyware & Malware:** Standard gallery files, cloud drives, and email folders do not restrict screenshots or screen recording. Malicious background threads can silently capture sensitive credential details.
2.  **Untrusted Device Runtime:** Standard apps running on rooted/jailbroken devices are susceptible to run-time memory inspections, enabling attackers to extract keys or duplicate session variables.
3.  **Insecure Sharing Channels:** Users share documents over instant messengers (WhatsApp, Telegram) or email, resulting in scattered files, loss of access control, and permanent digital trails on third-party servers.
4.  **Over-Sharing of Personal Data:** Presenting a physical driver's license or national ID card reveals full date of birth, address, and document numbers, even when only a name or age verification is needed.

---

## 3. The ONEID Solution (The "How")
ONEID addresses these problems through five security pillars:
1.  **Application Integrity Shield:** Anti-tampering and run-time security checks prevent execution on compromised devices.
2.  **Screen Capture Defense:** Disables screen capturing (`FLAG_SECURE`) to block screenshots and recording.
3.  **Encrypted Local Storage:** AES encryption secures local credential caching.
4.  **Selective Disclosure (Verification Scanner):** Temporary QR codes share specific claims (e.g., "Over 18" or "Authorized") without exposing full document images.
5.  **Verified Family Sharing Portal:** Safe, peer-to-peer sharing with instant access controls and revokability.

---

## 4. Key Screens & User Flow Specifications

### 1. Splash Screen & Integrity Verification (`splash_screen.dart`)
*   **Functional Purpose:** Conducts immediate app-integrity validation checks before initializing UI.
*   **Security Mechanisms:**
    *   Invokes Kotlin/Java native methods through a `MethodChannel` (`com.oneid.app/security`).
    *   `isRooted` Check: Inspects system directories for su binaries and test-keys.
    *   `verifySignature` Check: Compares the running app's SHA-256 signature with the hardcoded expected developer signature to block repackaged/cloned binaries.
*   **UI Flow:** Shows a clean splash loading logo. If checks fail, it replaces the entire tree with a **"Security Access Blocked"** overlay.

### 2. Onboarding Flow (`onboarding_page.dart`)
*   **Functional Purpose:** Highlights value propositions to first-time users.
*   **Visual Elements:** Interactive illustrations explaining secure vaulting, scanning verifications, and family circles.

### 3. SIM Binding Phone Login (`phone_login_page.dart`)
*   **Functional Purpose:** Establishes a verified identity binding by tying the user's account directly to the device's active physical SIM card.
*   **Mechanism:** `mobile_number` and `permission_handler` libraries are used to auto-detect and read SIM slot carrier details, preventing SIM-swapping or remote OTP bypasses.

### 4. Setup Profile (`profile_setup_page.dart`)
*   **Functional Purpose:** Collects basic user details to populate their core identity card.
*   **Form Fields:** Full Name, Date of Birth, Email Address, and Profile Picture.

### 5. PIN Setup & PIN Lock (`pin_setup_page.dart`, `pin_lock_page.dart`)
*   **Functional Purpose:** Protects the app when it is run, put in the background, or resumed.
*   **Mechanism:** Custom local key storage. The user sets a 4-digit security PIN. Biometric options (FaceID/Fingerprint) hook directly to local secure storage.

### 6. Home Dashboard (`home_page.dart`)
*   **Functional Purpose:** Central navigational hub containing status notifications, quick action buttons, and pinned card mockups.
*   **Features:** Shortcut to QR scanner, notifications page link, and recent activity log.

### 7. Documents Vault (`documents_page.dart`)
*   **Functional Purpose:** Stores and displays documents categorized into:
    *   **Personal Cards:** National Identity Card, Driving License, Passports.
    *   **Academic Credentials:** College Degrees, Certificates.
    *   **Health Docs:** Vaccination Certificates, Health Insurance Cards.
*   **Core Operations:** User can view, add new documents, or download PDF files safely.

### 8. QR Code Generator & Scanner (`scanner_page.dart`)
*   **Functional Purpose:** Allows two devices running ONEID to verify credentials securely.
*   **Flow:**
    *   **Generate QR:** Creates a signed, time-bound (expires in 30 seconds) QR token representing a user's verified claim.
    *   **Scan QR:** Captures the QR code, parses the data, and checks the signature against public keys to display verification confirmation.

### 9. Family Sharing Portal (`family_page.dart`)
*   **Functional Purpose:** Safe collaborative sharing space for relatives.
*   **Flow:** Add member -> select permission level -> grant access to select documents.

### 10. Settings & Customization (`settings_page.dart`)
*   **Functional Purpose:** General settings manager.
*   **Features:** Real-time theme toggles (Dark/Light mode via Riverpod provider), Security levels (Standard, High-Sec), Log out, and Privacy Policy viewing.

---

## 5. Technology Stack & Architectural Patterns
*   **Framework:** Flutter (Cross-platform Dart implementation)
*   **State Management:** Flutter Riverpod (Provides compile-safe state providers, decoupled business logic, and reactive rebuild cycles)
*   **Database & Cloud Backend:** Firebase Suite:
    *   *Firebase Auth:* User authentication credentials sync.
    *   *SIM Binding Core:* Device-specific physical SIM card validation (`mobile_number` integration).
    *   *Cloud Firestore:* Structured user profiles, notifications, and metadata.
    *   *Firebase Storage:* Encrypted document assets.
*   **Security Libraries:**
    *   `flutter_windowmanager_plus` for native `FLAG_SECURE` overlays.
    *   Custom native Method Channels (`com.oneid.app/security`) for low-level system checks.
*   **Architecture Pattern:** Feature-first directory design combined with Clean Architecture principles:
    ```
    lib/
    ├── app/               # Router, theme, global providers
    ├── core/              # Shared services, utilities, network clients
    └── features/          # Feature domains (auth, documents, family, etc.)
        └── [feature_name]/
            ├── data/          # Repositories & API sources
            └── presentation/  # Widgets, Pages, and Providers
    ```
