import Foundation
import Combine
import FirebaseFirestore

@MainActor
final class CampService: ObservableObject {
    @Published private(set) var players: [UserProfile] = []
    @Published private(set) var coaches: [UserProfile] = []
    @Published private(set) var campConfig: CampConfig = .default
    @Published private(set) var attendanceRecords: [AttendanceRecord] = []
    @Published private(set) var notifications: [CampNotificationItem] = []
    @Published var errorMessage: String?

    private var db: Firestore {
        FirebaseBootstrap.configureIfNeeded()
        return Firestore.firestore()
    }
    private var listeners: [ListenerRegistration] = []
    private var hasLoadedInitialNotifications = false
    private var seenNotificationIds: Set<String> = []

    private weak var notificationService: NotificationService?

    func attachNotificationService(_ service: NotificationService) {
        self.notificationService = service
    }

    func startListening(for role: UserRole) {
        stopListening()
        hasLoadedInitialNotifications = false
        seenNotificationIds.removeAll()

        let usersListener = db.collection("users")
            .addSnapshotListener { [weak self] snapshot, error in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if let error {
                        self.errorMessage = error.localizedDescription
                        return
                    }
                    let allUsers = snapshot?.documents.compactMap { try? $0.data(as: UserProfile.self) } ?? []
                    self.players = allUsers
                        .filter { $0.role == .player }
                        .sorted { $0.fullName.localizedCaseInsensitiveCompare($1.fullName) == .orderedAscending }
                    self.coaches = allUsers.filter { $0.role == .coach }
                }
            }

        let configListener = db.collection("camp").document("config")
            .addSnapshotListener { [weak self] snapshot, _ in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if let snapshot, snapshot.exists,
                       let config = try? snapshot.data(as: CampConfig.self) {
                        self.campConfig = config
                    }
                }
            }

        let attendanceListener = db.collection("attendance")
            .order(by: "timestamp", descending: true)
            .limit(to: 100)
            .addSnapshotListener { [weak self] snapshot, error in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if let error {
                        self.errorMessage = error.localizedDescription
                        return
                    }
                    self.attendanceRecords = snapshot?.documents.compactMap {
                        try? $0.data(as: AttendanceRecord.self)
                    } ?? []
                }
            }

        let notificationsListener = db.collection("notifications")
            .order(by: "createdAt", descending: true)
            .limit(to: 50)
            .addSnapshotListener { [weak self] snapshot, _ in
                Task { @MainActor [weak self] in
                    guard let self, let snapshot else { return }
                    let items = snapshot.documents.compactMap {
                        try? $0.data(as: CampNotificationItem.self)
                    }
                    self.notifications = items

                    if !self.hasLoadedInitialNotifications {
                        self.seenNotificationIds.formUnion(items.map(\.id))
                        if !snapshot.metadata.isFromCache {
                            self.hasLoadedInitialNotifications = true
                        }
                        return
                    }

                    let recentCutoff = Date().addingTimeInterval(-60)
                    let newItems = items.filter { !self.seenNotificationIds.contains($0.id) }
                    for item in newItems {
                        self.seenNotificationIds.insert(item.id)
                        guard item.createdAt >= recentCutoff else { continue }
                        if role == .coach || item.type == .announcement {
                            self.notificationService?.sendLocalNotification(
                                title: item.title,
                                body: item.body,
                                identifier: item.id
                            )
                        }
                    }
                }
            }

        listeners = [usersListener, configListener, attendanceListener, notificationsListener]
    }

    func stopListening() {
        listeners.forEach { $0.remove() }
        listeners.removeAll()
    }

    // MARK: - Computed Metrics

    var todayRecords: [AttendanceRecord] {
        let today = AttendanceRecord.todayDateKey()
        return attendanceRecords.filter { $0.dateKey == today }
    }

    func latestTodayRecord(for playerId: String) -> AttendanceRecord? {
        todayRecords.first { $0.playerId == playerId }
    }

    var arrivedCount: Int {
        players.filter(\.arrivedAtCamp).count
    }

    var checkedInTodayCount: Int {
        let checkedInIds = Set(todayRecords.filter { $0.status == .present || $0.status == .late }.map(\.playerId))
        return checkedInIds.count
    }

    var availableCount: Int {
        players.filter { $0.availability == .available }.count
    }

    var limitedOrInjuredCount: Int {
        players.filter { $0.availability == .limited || $0.availability == .injured }.count
    }

    var readinessPercentage: Double {
        guard !players.isEmpty else { return 0 }
        let ready = players.filter { $0.arrivedAtCamp && $0.availability == .available }.count
        return Double(ready) / Double(players.count)
    }

    // MARK: - Player Check-In

    func submitQRCheckIn(
        player: UserProfile,
        scannedValue: String,
        method: CheckInMethod,
        note: String = ""
    ) async throws -> AttendanceRecord {
        let decoded = QRCodeGenerator.decodeToken(from: scannedValue)
        let expectedToken = campConfig.activeQRToken.trimmingCharacters(in: .whitespacesAndNewlines)
        guard decoded.token.caseInsensitiveCompare(expectedToken) == .orderedSame else {
            throw NSError(
                domain: "CampTrack",
                code: 400,
                userInfo: [NSLocalizedDescriptionKey: "Invalid or expired QR check-in code. Please scan the active camp QR."]
            )
        }

        let recordId = "\(player.uid)_\(AttendanceRecord.todayDateKey())_\(Int(Date().timeIntervalSince1970))"
        let record = AttendanceRecord(
            id: recordId,
            playerId: player.uid,
            playerName: player.fullName,
            jerseyNumber: player.jerseyNumber,
            position: player.position,
            dateKey: AttendanceRecord.todayDateKey(),
            sessionName: decoded.sessionName ?? campConfig.activeSessionName,
            status: .present,
            checkInMethod: method,
            qrToken: decoded.token,
            availability: player.availability == .inTransit ? .available : player.availability,
            note: note,
            timestamp: Date()
        )

        try db.collection("attendance").document(recordId).setData(from: record)

        var userUpdates: [String: Any] = [
            "arrivedAtCamp": true,
            "lastCheckInAt": Timestamp(date: Date())
        ]
        if player.availability == .inTransit {
            userUpdates["availability"] = PlayerAvailability.available.rawValue
        }
        try await db.collection("users").document(player.uid).setData(userUpdates, merge: true)

        await postNotification(
            title: "Player Check-In: \(player.fullName)",
            body: "\(player.fullName) checked in for \(record.sessionName).",
            type: player.arrivedAtCamp ? .attendance : .arrival,
            playerId: player.uid,
            playerName: player.fullName
        )

        return record
    }

    // MARK: - Coach Attendance & Player Management

    func coachMarkAttendance(
        player: UserProfile,
        status: AttendanceStatus,
        note: String = ""
    ) async {
        let recordId = "\(player.uid)_\(AttendanceRecord.todayDateKey())_\(Int(Date().timeIntervalSince1970))"
        let record = AttendanceRecord(
            id: recordId,
            playerId: player.uid,
            playerName: player.fullName,
            jerseyNumber: player.jerseyNumber,
            position: player.position,
            dateKey: AttendanceRecord.todayDateKey(),
            sessionName: campConfig.activeSessionName,
            status: status,
            checkInMethod: .coachOverride,
            qrToken: campConfig.activeQRToken,
            availability: player.availability,
            note: note,
            timestamp: Date()
        )

        do {
            try db.collection("attendance").document(recordId).setData(from: record)
            if status == .present || status == .late {
                try await db.collection("users").document(player.uid).setData([
                    "arrivedAtCamp": true,
                    "lastCheckInAt": Timestamp(date: Date())
                ], merge: true)
            }
            await postNotification(
                title: "Attendance Updated",
                body: "\(player.fullName) marked \(status.displayName) for \(campConfig.activeSessionName).",
                type: .attendance,
                playerId: player.uid,
                playerName: player.fullName
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func updateAvailability(for player: UserProfile, availability: PlayerAvailability, note: String) async {
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let currentNote = player.availabilityNote.trimmingCharacters(in: .whitespacesAndNewlines)
        guard player.availability != availability || currentNote != trimmedNote else { return }

        do {
            try await db.collection("users").document(player.uid).setData([
                "availability": availability.rawValue,
                "availabilityNote": trimmedNote
            ], merge: true)

            await postNotification(
                title: "Availability Update: \(player.fullName)",
                body: "\(player.fullName) is now \(availability.displayName)\(trimmedNote.isEmpty ? "" : " — \(trimmedNote)").",
                type: .availability,
                playerId: player.uid,
                playerName: player.fullName
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func updatePlayerProfile(_ profile: UserProfile) async {
        do {
            try db.collection("users").document(profile.uid).setData(from: profile, merge: true)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Camp Config & QR Management

    func updateCampConfig(_ config: CampConfig) async {
        do {
            try db.collection("camp").document("config").setData(from: config, merge: true)
            self.campConfig = config
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func regenerateQRToken(sessionName: String? = nil) async {
        var updated = campConfig
        let suffix = String(UUID().uuidString.prefix(6)).uppercased()
        updated.activeQRToken = "CAMP-\(suffix)"
        if let sessionName, !sessionName.isEmpty {
            updated.activeSessionName = sessionName
        }
        updated.qrUpdatedAt = Date()
        await updateCampConfig(updated)
    }

    func postNotification(
        title: String,
        body: String,
        type: CampNotificationType,
        playerId: String? = nil,
        playerName: String? = nil
    ) async {
        let id = UUID().uuidString
        let item = CampNotificationItem(
            id: id,
            title: title,
            body: body,
            type: type,
            playerId: playerId,
            playerName: playerName,
            createdAt: Date()
        )
        try? db.collection("notifications").document(id).setData(from: item)
    }
}
