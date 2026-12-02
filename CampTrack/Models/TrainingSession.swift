import Foundation

enum TrainingType: String, Codable, CaseIterable, Identifiable {
    case football = "Football Practice"
    case fitness = "Fitness"
    case recovery = "Recovery"
    case tactical = "Tactical Session"
    case other = "Other"

    var id: String { rawValue }
}

struct TrainingSession: Codable, Identifiable, Equatable {
    let id: String
    var title: String
    var trainingType: TrainingType
    var date: Date
    var endDate: Date
    var venue: String
    var description: String
    let createdBy: String

    static func draft(venue: String, coachID: String) -> TrainingSession {
        let start = Date().addingTimeInterval(3600)
        return TrainingSession(
            id: UUID().uuidString, title: "", trainingType: .football,
            date: start, endDate: start.addingTimeInterval(3600),
            venue: venue, description: "", createdBy: coachID
        )
    }

    var isValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !venue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        endDate > date
    }
}
