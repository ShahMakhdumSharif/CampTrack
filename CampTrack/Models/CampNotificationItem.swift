import Foundation

enum CampNotificationType: String, Codable {
    case arrival
    case attendance
    case availability
    case announcement

    var systemImage: String {
        switch self {
        case .arrival: return "figure.walk.arrival"
        case .attendance: return "qrcode.viewfinder"
        case .availability: return "heart.text.square.fill"
        case .announcement: return "megaphone.fill"
        }
    }
}

struct CampNotificationItem: Codable, Identifiable, Equatable {
    let id: String
    let title: String
    let body: String
    let type: CampNotificationType
    let playerId: String?
    let playerName: String?
    let createdAt: Date
}
