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

## Added training modules

Both modules are available under **Training Tools** on the Coach Dashboard and the player's My Camp screen. The original tabs and attendance workflow remain unchanged.

### Training Schedule
- Coaches add, view, edit and delete training sessions; players view them in real time.
- A session includes title, training type, start/end date and time, venue and instructions.
- The form uses `@State` and passes its draft to reusable `@Binding` fields. The schedule owns `ScheduleViewModel` through `@StateObject`, while the detail and form views receive it through `@ObservedObject`.
- A Firestore snapshot listener publishes changes; `NavigationLink(value:)` and `.navigationDestination(for:)` open a live session detail.
- Sessions use the `trainingSessions/{id}` collection. The fields are `id`, `title`, `trainingType`, `date`, `endDate`, `venue`, `description`, and `createdBy`.
- A session does not automatically change the coach's active QR token or generate attendance records. That existing workflow remains separate.
- See [SCHEDULE_FIRESTORE_RULES.md](SCHEDULE_FIRESTORE_RULES.md) for the new collection rules and the original self-selected coach role limitation.

### Camp Weather
- Both roles can open the current conditions and three-day forecast, using the camp coordinates already configured by the coach.
- Open-Meteo's HTTPS Forecast API is requested with `URLSession`; `JSONDecoder` decodes the current and daily weather models. No extra SDK or API key is required for the educational, non-commercial use of the public endpoint.
- The screen displays temperature, humidity, wind speed, daily high/low, rain probability and simple planning suggestions. It includes loading/error/retry states and updates when camp coordinates change. The forecast is not a safety guarantee.
- Set the real venue coordinates in Camp Settings; the original project includes default demonstration coordinates. Internet access is required.
- Weather data attribution: https://open-meteo.com/ (API documentation: https://open-meteo.com/en/docs).

### Course coverage (new implementation)

| Topic | Where to demonstrate |
| --- | --- |
| Lazy property | `ScheduleViewModel.dayFormatter` |
| Firebase CRUD | `ScheduleViewModel.startListening`, `save`, `delete` |
| NavigationLink / navigationDestination | `CampToolsCard`, `TrainingScheduleView` |
| @State / @Binding | `TrainingFormView`, `TrainingSessionFields` |
| @StateObject / @ObservedObject | `TrainingScheduleView`, `TrainingDetailView`, `TrainingFormView` |
| ObservableObject / @Published | `ScheduleViewModel`, `WeatherViewModel` |
| @EnvironmentObject | `CampToolsCard` destinations: `TrainingScheduleView`, `WeatherView` |
| Codable / JSONDecoder / URLSession | `TrainingSession`, `WeatherResponse`, `WeatherViewModel` |
| Range, switch, optional values, computed properties | `WeatherAPI`, `WeatherCondition`, `DailyWeather`, `TrainingSession` |

### Running and testing

1. Extract the ZIP, open `CampTrack.xcodeproj` using the same Xcode version that supports the original project's `.xcproj` format and deployment target. Those settings and Firebase package pins are unchanged.
2. Keep the bundled Firebase configuration or replace it with your own matching `GoogleService-Info.plist`; enable Email/Password authentication and Firestore. Merge the schedule rules into your existing rules before testing.
3. Build/run on an iOS simulator or device. Set the venue through the coach dashboard settings.
4. Coach: create a session, verify it appears, open its details, edit, and delete it after confirming. Test an empty title and invalid date range.
5. Player: open the schedule and verify the coach's changes appear in real time and no write buttons appear. Check server-side permission denial for a player write using Firebase's rules testing tools.
6. Both roles: open Camp Weather, refresh, change camp coordinates, and test offline error/retry behavior. Compare the displayed forecast time and venue against your configured location.
7. Regression check: login/logout, QR generation/check-in, availability, roster, attendance, profile and updates.

Automated checks included: `bash Tests/run-model-checks.sh` runs Foundation-only model tests (no Firebase credentials needed). The entire Swift source tree was syntax-parsed using Swift 6.2.1 on Linux; the model checks passed. Full iOS compilation, simulator UI, live API requests and Firebase integration were not verified in that environment. The manual steps above remain necessary.
