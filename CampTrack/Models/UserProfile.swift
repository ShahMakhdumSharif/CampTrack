import Foundation

enum UserRole: String, Codable, CaseIterable, Identifiable {
    case player
    case coach

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .player: return "Player"
        case .coach: return "Coach / Manager"
        }
    }
}

enum PlayerAvailability: String, Codable, CaseIterable, Identifiable {
    case available
    case limited
    case injured
    case inTransit = "in_transit"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .available: return "Available"
        case .limited: return "Limited"
        case .injured: return "Injured"
        case .inTransit: return "In Transit"
        }
    }

    var systemImage: String {
        switch self {
        case .available: return "checkmark.circle.fill"
        case .limited: return "exclamationmark.triangle.fill"
        case .injured: return "cross.case.fill"
        case .inTransit: return "airplane"
        }
    }
}

struct UserProfile: Codable, Identifiable, Equatable {
    var id: String { uid }
    let uid: String
    var email: String
    var fullName: String
    var role: UserRole
    var jerseyNumber: String
    var position: String
    var phone: String
    var availability: PlayerAvailability
    var availabilityNote: String
    var arrivedAtCamp: Bool
    var lastCheckInAt: Date?
    var fcmToken: String?
    var createdAt: Date

    init(
        uid: String,
        email: String,
        fullName: String,
        role: UserRole,
        jerseyNumber: String = "",
        position: String = "Midfielder",
        phone: String = "",
        availability: PlayerAvailability = .inTransit,
        availabilityNote: String = "",
        arrivedAtCamp: Bool = false,
        lastCheckInAt: Date? = nil,
        fcmToken: String? = nil,
        createdAt: Date = Date()
    ) {
        self.uid = uid
        self.email = email
        self.fullName = fullName
        self.role = role
        self.jerseyNumber = jerseyNumber
        self.position = position
        self.phone = phone
        self.availability = availability
        self.availabilityNote = availabilityNote
        self.arrivedAtCamp = arrivedAtCamp
        self.lastCheckInAt = lastCheckInAt
        self.fcmToken = fcmToken
        self.createdAt = createdAt
    }

    var initials: String {
        let parts = fullName.split(separator: " ")
        let letters = parts.prefix(2).compactMap { $0.first }
        return letters.isEmpty ? "CT" : String(letters).uppercased()
    }
}
