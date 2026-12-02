import Foundation
import Combine
import FirebaseAuth
import FirebaseFirestore

@MainActor
final class ScheduleViewModel: ObservableObject {
    @Published private(set) var sessions: [TrainingSession] = []
    @Published private(set) var isLoading = true
    @Published private(set) var errorMessage: String?

    private var db: Firestore { Firestore.firestore() }
    private var listener: ListenerRegistration?
    private var listenerGeneration = UUID()

    // Created only when first needed (Lab 2: lazy properties).
    private lazy var dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        return formatter
    }()

    init() {
        FirebaseBootstrap.configureIfNeeded()
        startListening()
    }

    deinit {
        listener?.remove()
    }

    func dayLabel(for date: Date) -> String {
        dayFormatter.string(from: date)
    }

    func startListening() {
        listener?.remove()
        let generation = UUID()
        listenerGeneration = generation
        isLoading = true
        errorMessage = nil

        listener = db.collection("trainingSessions").order(by: "date")
            .addSnapshotListener { [weak self] snapshot, error in
                Task { @MainActor [weak self] in
                    guard let self, self.listenerGeneration == generation else { return }
                    self.isLoading = false
                    if let error {
                        self.errorMessage = error.localizedDescription
                        return
                    }
                    let documents = snapshot?.documents ?? []
                    self.sessions = documents.compactMap { document in
                        guard let session = try? document.data(as: TrainingSession.self),
                              session.id == document.documentID else { return nil }
                        return session
                    }
                    self.errorMessage = self.sessions.count == documents.count
                        ? nil : "Some training sessions could not be read."
                }
            }
    }

    func save(_ session: TrainingSession, isEditing: Bool, profile: UserProfile) async throws {
        try requireCoach(profile)
        guard session.isValid else {
            throw ScheduleError.invalidSession
        }
        let reference = db.collection("trainingSessions").document(session.id)
        let fields: [String: Any] = [
            "title": session.title.trimmingCharacters(in: .whitespacesAndNewlines),
            "trainingType": session.trainingType.rawValue,
            "date": Timestamp(date: session.date),
            "endDate": Timestamp(date: session.endDate),
            "venue": session.venue.trimmingCharacters(in: .whitespacesAndNewlines),
            "description": session.description.trimmingCharacters(in: .whitespacesAndNewlines)
        ]
        if isEditing {
            // updateData fails if another coach already deleted the document.
            try await reference.updateData(fields)
        } else {
            var data = fields
            data["id"] = session.id
            data["createdBy"] = profile.uid
            try await reference.setData(data)
        }
    }

    func delete(_ session: TrainingSession, profile: UserProfile) async throws {
        try requireCoach(profile)
        try await db.collection("trainingSessions").document(session.id).delete()
    }

    private func requireCoach(_ profile: UserProfile) throws {
        guard profile.role == .coach, Auth.auth().currentUser?.uid == profile.uid else {
            throw ScheduleError.coachRequired
        }
    }
}

private enum ScheduleError: LocalizedError {
    case invalidSession, coachRequired

    var errorDescription: String? {
        switch self {
        case .invalidSession: return "Enter a title and venue, and choose an end time after the start."
        case .coachRequired: return "Only signed-in coaches can change the schedule."
        }
    }
}
