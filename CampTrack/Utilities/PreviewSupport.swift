import Foundation
import CoreLocation
import FirebaseCore

enum FirebaseBootstrap {
    static func configureIfNeeded() {
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }
}

#if DEBUG
@MainActor
enum PreviewData {
    static let coach = UserProfile(
        uid: "coach-preview-1",
        email: "coach@camptrack.app",
        fullName: "Coach Repon",
        role: .coach,
        phone: "01700000001",
        availability: .available,
        arrivedAtCamp: true
    )

    static let playerRuhan = UserProfile(
        uid: "player-ruhan",
        email: "ruhan@gmail.com",
        fullName: "Ruhan",
        role: .player,
        jerseyNumber: "10",
        position: "Forward",
        phone: "01920243428",
        availability: .available,
        arrivedAtCamp: true,
        lastCheckInAt: Date()
    )

    static let trainingSessions: [TrainingSession] = [
        TrainingSession.draft(venue: "Central Field, KUET", coachID: coach.uid)
    ]

    static let kuetCoordinate = CLLocationCoordinate2D(latitude: 22.8997, longitude: 89.5026)

    /// Live Firebase-backed services for interactive Xcode Previews.
    static func authService(signedInAs profile: UserProfile? = nil) -> AuthService {
        FirebaseBootstrap.configureIfNeeded()
        return AuthService()
    }

    static func campService(role: UserRole = .coach) -> CampService {
        FirebaseBootstrap.configureIfNeeded()
        let service = CampService()
        service.startListening(for: role)
        return service
    }

    static func notificationService() -> NotificationService {
        FirebaseBootstrap.configureIfNeeded()
        return NotificationService()
    }

    static func scheduleViewModel() -> ScheduleViewModel {
        FirebaseBootstrap.configureIfNeeded()
        return ScheduleViewModel()
    }
}
#endif
