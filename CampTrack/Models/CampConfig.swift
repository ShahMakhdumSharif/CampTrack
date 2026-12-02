import Foundation
import CoreLocation

struct CampConfig: Codable, Equatable {
    var campName: String
    var tournamentName: String
    var tournamentStartDate: Date
    var venueName: String
    var latitude: Double
    var longitude: Double
    var activeQRToken: String
    var activeSessionName: String
    var qrUpdatedAt: Date

    static let `default` = CampConfig(
        campName: "Pre-Tournament National Camp",
        tournamentName: "Championship Cup 2026",
        tournamentStartDate: Calendar.current.date(byAdding: .day, value: 10, to: Date()) ?? Date(),
        venueName: "Central Field, KUET",
        latitude: 22.8997,
        longitude: 89.5026,
        activeQRToken: "CAMP-2026-ARRIVAL",
        activeSessionName: "Camp Arrival & Morning Check-In",
        qrUpdatedAt: Date()
    )

    var venueCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var daysUntilTournament: Int {
        let start = Calendar.current.startOfDay(for: Date())
        let end = Calendar.current.startOfDay(for: tournamentStartDate)
        return max(0, Calendar.current.dateComponents([.day], from: start, to: end).day ?? 0)
    }
}
