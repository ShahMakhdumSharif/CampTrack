import SwiftUI

struct PlayerRosterView: View {
    @EnvironmentObject private var campService: CampService

    @State private var searchText = ""
    @State private var filter: RosterFilter = .all
    @State private var selectedPlayer: UserProfile?

    enum RosterFilter: String, CaseIterable, Identifiable {
        case all = "All"
        case arrived = "Arrived"
        case pending = "Pending"
        case available = "Available"
        case limited = "Limited/Injured"

        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Filter", selection: $filter) {
                    ForEach(RosterFilter.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)

                List {
                    if filteredPlayers.isEmpty {
                        ContentUnavailableView(
                            "No Players Found",
                            systemImage: "person.3",
                            description: Text("Players who sign up with the Player role will appear here automatically.")
                        )
                    } else {
                        ForEach(filteredPlayers) { player in
                            Button {
                                selectedPlayer = player
                            } label: {
                                playerRow(player)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
            .navigationTitle("Squad Roster (\(filteredPlayers.count))")
            .searchable(text: $searchText, prompt: "Search player, #jersey, position")
            .sheet(item: $selectedPlayer) { player in
                PlayerDetailSheet(player: player)
            }
        }
    }

    private var filteredPlayers: [UserProfile] {
        campService.players.filter { player in
            let matchesFilter: Bool = {
                switch filter {
                case .all: return true
                case .arrived: return player.arrivedAtCamp
                case .pending: return !player.arrivedAtCamp
                case .available: return player.availability == .available
                case .limited: return player.availability == .limited || player.availability == .injured
                }
            }()

            guard matchesFilter else { return false }
            let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            if query.isEmpty { return true }
            return player.fullName.localizedCaseInsensitiveContains(query)
                || player.position.localizedCaseInsensitiveContains(query)
                || player.jerseyNumber.localizedCaseInsensitiveContains(query)
        }
    }

    private func playerRow(_ player: UserProfile) -> some View {
        let todayRecord = campService.latestTodayRecord(for: player.uid)

        return HStack(spacing: 12) {
            AvatarView(
                initials: player.initials,
                color: CampTheme.color(for: player.availability),
                size: 42
            )

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(player.fullName)
                        .font(.subheadline.weight(.semibold))
                    if !player.jerseyNumber.isEmpty {
                        Text("#\(player.jerseyNumber)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(CampTheme.primary)
                    }
                }

                Text(player.position)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(spacing: 6) {
                    StatusBadge(
                        text: player.availability.displayName,
                        color: CampTheme.color(for: player.availability),
                        systemImage: player.availability.systemImage
                    )
                    if let todayRecord {
                        StatusBadge(
                            text: todayRecord.status.displayName,
                            color: CampTheme.color(for: todayRecord.status)
                        )
                    } else if !player.arrivedAtCamp {
                        StatusBadge(text: "Not Arrived", color: .secondary)
                    }
                }
            }

            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }
}

private struct PlayerDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var campService: CampService

    let player: UserProfile

    @State private var fullName = ""
    @State private var jerseyNumber = ""
    @State private var position = "Midfielder"
    @State private var phone = ""
    @State private var availability: PlayerAvailability = .available
    @State private var availabilityNote = ""
    @State private var attendanceNote = ""
    @State private var isMarkingAttendance = false

    private let positions = ["Goalkeeper", "Defender", "Midfielder", "Forward"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Player Info") {
                    TextField("Full Name", text: $fullName)
                    TextField("Jersey #", text: $jerseyNumber)
                        .keyboardType(.numberPad)
                    Picker("Position", selection: $position) {
                        ForEach(positions, id: \.self) { pos in
                            Text(pos).tag(pos)
                        }
                    }
                    TextField("Phone", text: $phone)
                        .keyboardType(.phonePad)
                }

                Section("Availability") {
                    Picker("Status", selection: $availability) {
                        ForEach(PlayerAvailability.allCases) { item in
                            Text(item.displayName).tag(item)
                        }
                    }
                    TextField("Medical / Training Note", text: $availabilityNote)
                }

                Section("Mark Today's Attendance") {
                    TextField("Session Note (optional)", text: $attendanceNote)
                    HStack {
                        ForEach(AttendanceStatus.allCases) { status in
                            Button(status.displayName) {
                                guard !isMarkingAttendance else { return }
                                isMarkingAttendance = true
                                Task {
                                    await campService.coachMarkAttendance(
                                        player: player,
                                        status: status,
                                        note: attendanceNote
                                    )
                                    isMarkingAttendance = false
                                    dismiss()
                                }
                            }
                            .buttonStyle(.plain)
                            .disabled(isMarkingAttendance)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(CampTheme.color(for: status).opacity(0.16))
                            .foregroundStyle(CampTheme.color(for: status))
                            .clipShape(Capsule())
                        }
                    }
                }
            }
            .navigationTitle(player.fullName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            var updated = player
                            updated.fullName = fullName
                            updated.jerseyNumber = jerseyNumber
                            updated.position = position
                            updated.phone = phone
                            updated.availability = availability
                            updated.availabilityNote = availabilityNote
                            await campService.updatePlayerProfile(updated)
                            dismiss()
                        }
                    }
                }
            }
            .onAppear {
                fullName = player.fullName
                jerseyNumber = player.jerseyNumber
                position = player.position
                phone = player.phone
                availability = player.availability
                availabilityNote = player.availabilityNote
            }
        }
    }
}


#Preview {
    PlayerRosterView()
        .environmentObject(PreviewData.campService())
}
