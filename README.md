# CampTrack

**CampTrack** is a SwiftUI + Firebase iOS application for managing and monitoring player arrivals, daily training attendance, and squad readiness ahead of an upcoming tournament.

## Features
- **Firebase Authentication (`AuthService`)**: Email/password sign-in and sign-up with role-based onboarding (`Player` or `Coach / Manager`), plus password reset.
- **Player Management & Profile Maintenance (`PlayerRosterView`, `ProfileView`)**: Players maintain their jersey number, position, phone, and availability (`Available`, `Limited`, `Injured`, `In Transit`). Coaches can search/filter the squad, edit player details, and override daily attendance.
- **QR Code Arrival Check-In (`CoachQRGeneratorView`, `PlayerCheckInView`, `QRScannerView`)**: Coaches generate session-specific QR codes using CoreImage (`CIQRCodeGenerator`) with a copyable fallback code. Players scan via `AVCaptureSession` or enter the code manually.
- **Location-Based Verification (`LocationService`, `CampSettingsView`)**: Uses `CoreLocation` to measure the player's distance from the configured camp venue and flags whether the check-in is within the allowed geofence radius.
- **Real-Time Coach Dashboard (`CoachDashboardView`)**: Live Firestore snapshot listeners track tournament countdown, squad readiness percentage, arrival counts, availability breakdown, and a live check-in feed.
- **Push & Local Notifications (`NotificationService`, `NotificationsView`)**: Integrates `UNUserNotificationCenter` and `FirebaseMessaging` (FCM token sync to Firestore), and delivers real-time local alerts when players arrive, check in, or update availability.

## Project Structure
```
CampTrack/
├── CampTrackApp.swift              # App entry point, FirebaseCore & APNs setup
├── ContentView.swift
├── Models/
│   ├── AttendanceRecord.swift
│   ├── CampConfig.swift
│   ├── CampNotificationItem.swift
│   └── UserProfile.swift
├── Services/
│   ├── AuthService.swift
│   ├── CampService.swift
│   ├── LocationService.swift
│   └── NotificationService.swift
├── Utilities/
│   ├── QRCodeGenerator.swift
│   └── Theme.swift
└── Views/
    ├── RootView.swift
    ├── Auth/AuthView.swift
    ├── Coach/
    │   ├── CampSettingsView.swift
    │   ├── CoachDashboardView.swift
    │   ├── CoachQRGeneratorView.swift
    │   └── PlayerRosterView.swift
    ├── Player/
    │   ├── PlayerCheckInView.swift
    │   ├── PlayerHomeView.swift
    │   └── QRScannerView.swift
    └── Shared/
        ├── Components.swift
        ├── NotificationsView.swift
        └── ProfileView.swift
```

## Firebase Setup Notes
1. Ensure **Email/Password** sign-in is enabled in Firebase Authentication.
2. Create a **Firestore** database (collections used: `users`, `camp/config`, `attendance`, `notifications`).
3. For remote push notifications on a physical device, enable the **Push Notifications** capability in Xcode and upload your APNs key in Firebase Cloud Messaging settings.
