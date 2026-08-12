# ONEID OJT Presentation Outline

This document provides a slide-by-slide layout for the **ONEID** On-the-Job Training (OJT) Project Presentation.

---

## Slide 1: Title Slide (The Face of the Project)
*   **Slide Title:** ONEID: Next-Generation Secure Digital Identity Wallet
*   **Sub-title:** Empowering users with tamper-proof, secure identity and document management.
*   **Content:**
    *   Presented by: [Your Name / Team Name]
    *   OJT Semester 5 Project
    *   Powered by Flutter & Firebase
*   **Visual Suggestion:** Dark mode UI mockup of the splash screen, showing a glowing security shield logo.

---

## Slide 2: Problem Statement
*   **Slide Title:** The Digital Identity Crisis
*   **Key Problems:**
    1.  **Physical Vulnerability:** Carrying physical IDs (National ID, License, Health Cards) risks loss, theft, and wear.
    2.  **Weak Digital Security:** Standard storage apps (Galleries, Notes) lack encryption, exposing sensitive data to malware or unauthorized eyes.
    3.  **Rooted/Compromised Devices:** Mobile apps running on rooted/jailbroken devices can have their memory inspected, leading to credential theft.
    4.  **Credential Tampering:** Hard to verify if a shared digital document is authentic or cloned.
    5.  **Privacy Exposure:** Sharing a document usually reveals the entire page, exposing unnecessary personal details.

---

## Slide 3: The Solution - ONEID
*   **Slide Title:** ONEID: The Secure Identity Vault
*   **Key Solutions:**
    1.  **AES-Encrypted Wallet:** Stores categorized digital documents (Personal, Health, Education) securely.
    2.  **Anti-Screenshot & Capture Protection:** Employs `FLAG_SECURE` to prevent unauthorized screen captures or screen recordings.
    3.  **Device Integrity & Anti-Tampering:** Run-time checks to verify app signatures and detect rooted/compromised environments.
    4.  **Zero-Knowledge Sharing (QR Code):** Share only verified details using secure QR codes instead of displaying full documents.
    5.  **SIM Binding Verification:** Verifies the physical SIM card inside the device, eliminating OTP interception risks.

---

## Slide 4: Tech Stack & Architecture
*   **Slide Title:** Technical Foundation
*   **Core Technologies:**
    *   **Frontend:** Flutter (Dart) for high-performance cross-platform rendering.
    *   **State Management:** Flutter Riverpod for reactive and clean data flow.
    *   **Backend & Security:** Firebase (Auth, Firestore, Cloud Storage) + local database encryption.
    *   **SIM Detection:** `mobile_number` for automated SIM-card slot detection.
    *   **Security layer:** Native Method Channels (Java/Kotlin & Swift) for root check & SHA-256 signature verification.
*   **Architecture Pattern:** Clean Architecture (Data, Domain, Presentation) divided into Feature folders.

---

## Slide 5: Feature Walkthrough - Auth & Security
*   **Slide Title:** Entry & Device Integrity
*   **Key Screens & Flows:**
    *   **Splash Screen:** Conducts immediate integrity check (isRooted, verifySignature). If failed, locks UI.
    *   **Phone Login Screen:** Auto SIM-detect and binding verification instead of standard SMS OTP.
    *   **PIN Setup & Lock Screen:** Biometric-integrated PIN system for double-layered local authorization.
*   **Visual Suggestion:** Screenshots of Phone Login and PIN Lock screens side-by-side.

---

## Slide 6: Feature Walkthrough - Documents & Vault
*   **Slide Title:** Decentralized Document Vault
*   **Key Screens & Flows:**
    *   **Home Dashboard:** Summarizes notifications, quick action buttons, and pinned credentials.
    *   **Documents Page:** Tabbed categories (Personal, Academic, Professional) with secure download and local view features.
*   **Visual Suggestion:** Showcase of the dashboard layout showing category cards (e.g., National ID, Driving License).

---

## Slide 7: Feature Walkthrough - Scanner & Sharing
*   **Slide Title:** QR Code Verification & Scanner
*   **Key Screens & Flows:**
    *   **QR Generator:** Generates a secure, temporary, time-bound QR code representing specific verified attributes.
    *   **Scanner Page:** Camera interface designed to instantly scan, read, and verify other ONEID QR codes securely.
*   **Visual Suggestion:** Mockup of QR Scanner frame with a scanned credential preview overlay.

---

## Slide 8: Feature Walkthrough - Family Portal & Settings
*   **Slide Title:** Family Circle & Privacy Settings
*   **Key Screens & Flows:**
    *   **Family Page:** Manage family members, grant access, and view shared family documents.
    *   **Settings Page:** Seamless theme toggle (Dark/Light mode), privacy controls, and security level adjustment.
*   **Visual Suggestion:** Side-by-side layout of Family member list and the sleek Settings panel.

---

## Slide 9: Implementation & Testing Results
*   **Slide Title:** Production Readiness & Security Auditing
*   **Key Validation Milestones:**
    *   Verified screenshot blocking on Android emulator and real devices.
    *   Successfully tested root-detection method channel bypasses.
    *   Implemented Riverpod state providers for seamless page switching and authentication flows.
    *   Smooth offline support utilizing local cached preferences.

---

## Slide 10: Conclusion & Future Scope
*   **Slide Title:** Future Vision for ONEID
*   **Roadmap Features:**
    *   Integrate blockchain-based Decentralized Identifiers (DIDs).
    *   Offline peer-to-peer verification via Bluetooth Low Energy (BLE).
    *   Automatic renewal alerts for licenses and passports.
    *   Integration with government-issued API structures.
