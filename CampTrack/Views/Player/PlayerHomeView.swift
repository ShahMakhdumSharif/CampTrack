import SwiftUI

struct PlayerHomeView: View {
    @EnvironmentObject private var campService: CampService
    let player: UserProfile

    @State private var noteText = ""
    @State private var isUpdatingAvailability = false

    private var myRecords: [AttendanceRecord] {
        campService.attendanceRecords.filter { $0.playerId == player.uid }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    campHeaderCard
                    CampToolsCard(profile: player)
                    availabilityCard
                    historySection
                }
                .padding(16)
            }
            .background(CampTheme.background)
            .navigationTitle("My Camp")
            .onAppear {
                noteText = player.availabilityNote
            }
        }
    }

    private var campHeaderCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                AvatarView(initials: player.initials, color: CampTheme.primary, size: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text(player.fullName)
                        .font(.headline)
                    Text("\(player.position)\(player.jerseyNumber.isEmpty ? "" : " • #\(player.jerseyNumber)")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                StatusBadge(
                    text: player.availability.displayName,
                    color: CampTheme.color(for: player.availability),
                    systemImage: player.availability.systemImage
                )
            }

            Divider()

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(campService.campConfig.campName)
                        .font(.subheadline.weight(.semibold))
                    Text("\(campService.campConfig.venueName) • \(campService.campConfig.daysUntilTournament)d to \(campService.campConfig.tournamentName)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
        }
        .padding(16)
        .background(CampTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var availabilityCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Update Availability")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(PlayerAvailability.allCases) { item in
                    let isSelected = player.availability == item
                    Button {
                        Task {
                            isUpdatingAvailability = true
                            await campService.updateAvailability(for: player, availability: item, note: noteText)
                            isUpdatingAvailability = false
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: item.systemImage)
                            Text(item.displayName)
                                .font(.caption.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(isSelected ? CampTheme.color(for: item) : Color(.tertiarySystemFill))
                        .foregroundStyle(isSelected ? .white : .primary)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .disabled(isUpdatingAvailability)
                }
            }

            HStack {
                TextField("Optional note for coaches...", text: $noteText)
                    .textFieldStyle(.roundedBorder)
                Button("Save") {
                    Task {
                        isUpdatingAvailability = true
                        await campService.updateAvailability(
                            for: player,
                            availability: player.availability,
                            note: noteText
                        )
                        isUpdatingAvailability = false
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(CampTheme.primary)
                .disabled(isUpdatingAvailability)
            }
        }
        .padding(16)
        .background(CampTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recent Attendance")
                .font(.headline)

            if myRecords.isEmpty {
                Text("Your check-in history will appear here.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(CampTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                ForEach(myRecords.prefix(10)) { record in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(record.sessionName)
                                .font(.subheadline.weight(.medium))
                            Text("\(record.dateKey) • \(record.checkInMethod.displayName)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        StatusBadge(
                            text: record.status.displayName,
                            color: CampTheme.color(for: record.status)
                        )
                    }
                    .padding(12)
                    .background(CampTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
    }
}


#Preview {
    PlayerHomeView(player: PreviewData.playerRuhan)
        .environmentObject(PreviewData.campService())
}
