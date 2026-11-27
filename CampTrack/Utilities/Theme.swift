import SwiftUI

enum CampTheme {
    static let primary = Color(red: 0.08, green: 0.36, blue: 0.62)
    static let accent = Color(red: 0.07, green: 0.64, blue: 0.45)
    static let warning = Color(red: 0.90, green: 0.56, blue: 0.12)
    static let danger = Color(red: 0.82, green: 0.22, blue: 0.24)
    static let surface = Color(.secondarySystemGroupedBackground)
    static let background = Color(.systemGroupedBackground)

    static func color(for availability: PlayerAvailability) -> Color {
        switch availability {
        case .available: return accent
        case .limited: return warning
        case .injured: return danger
        case .inTransit: return .secondary
        }
    }

    static func color(for status: AttendanceStatus) -> Color {
        switch status {
        case .present: return accent
        case .late: return warning
        case .absent: return danger
        case .excused: return .blue
        }
    }
}
