import Foundation

enum AttendanceStatus: String, Codable, CaseIterable, Identifiable {
    case present
    case late
    case absent
    case excused

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .present: return "Present"
        case .late: return "Late"
        case .absent: return "Absent"
        case .excused: return "Excused"
        }
    }
}

enum CheckInMethod: String, Codable {
    case qr
    case manualCode = "manual_code"
    case coachOverride = "coach_override"

    var displayName: String {
        switch self {
        case .qr: return "QR Scan"
        case .manualCode: return "Check-In Code"
        case .coachOverride: return "Coach Marked"
        }
    }
}

struct AttendanceRecord: Codable, Identifiable, Equatable {
    let id: String
    let playerId: String
    let playerName: String
    let jerseyNumber: String
    let position: String
    let dateKey: String
    let sessionName: String
    var status: AttendanceStatus
    let checkInMethod: CheckInMethod
    let qrToken: String
    let latitude: Double?
    let longitude: Double?
    let distanceMeters: Double?
    let locationVerified: Bool
    let availability: PlayerAvailability
    var note: String
    let timestamp: Date

    static func todayDateKey(for date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
