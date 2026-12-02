import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var authService: AuthService
    @EnvironmentObject private var campService: CampService
    @EnvironmentObject private var notificationService: NotificationService

    let profile: UserProfile

    @State private var fullName = ""
    @State private var jerseyNumber = ""
    @State private var position = "Midfielder"
    @State private var phone = ""
    @State private var availability: PlayerAvailability = .available
    @State private var availabilityNote = ""
    @State private var isSaving = false
    @State private var savedBanner = false

    private let positions = ["Goalkeeper", "Defender", "Midfielder", "Forward"]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 14) {
                        AvatarView(initials: profile.initials, size: 54)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(profile.fullName)
                                .font(.headline)
                            Text(profile.email)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            StatusBadge(
                                text: profile.role.displayName,
                                color: CampTheme.primary,
                                systemImage: profile.role == .coach ? "whistle.fill" : "figure.soccer"
                            )
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Personal Details") {
                    TextField("Full Name", text: $fullName)
                    if profile.role == .player {
                        TextField("Jersey Number", text: $jerseyNumber)
                            .keyboardType(.numberPad)
                        Picker("Position", selection: $position) {
                            ForEach(positions, id: \.self) { pos in
                                Text(pos).tag(pos)
                            }
                        }
                    }
                    TextField("Phone Number", text: $phone)
                        .keyboardType(.phonePad)
                }

                if profile.role == .player {
                    Section("Camp Availability") {
                        Picker("Status", selection: $availability) {
                            ForEach(PlayerAvailability.allCases) { item in
                                Text(item.displayName).tag(item)
                            }
                        }
                        TextField("Availability Note (e.g., slight ankle tightness)", text: $availabilityNote)
                    }
                }

                Section("Notifications") {
                    HStack {
                        Text("Push & Camp Alerts")
                        Spacer()
                        Text(notificationStatusLabel)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if notificationService.authorizationStatus == .notDetermined {
                        Button("Enable Notifications") {
                            Task { await notificationService.requestAuthorization() }
                        }
                    }
                }

                Section {
                    Button {
                        Task { await saveProfile() }
                    } label: {
                        HStack {
                            Spacer()
                            if isSaving {
                                ProgressView()
                            } else {
                                Text("Save Changes")
                                    .fontWeight(.semibold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(fullName.trimmingCharacters(in: .whitespaces).isEmpty || isSaving)

                    if savedBanner {
                        Text("Profile updated successfully.")
                            .font(.caption)
                            .foregroundStyle(CampTheme.accent)
                    }
                }

                Section {
                    Button("Sign Out", role: .destructive) {
                        campService.stopListening()
                        authService.signOut()
                    }
                }
            }
            .navigationTitle("Profile")
            .onAppear { loadFields() }
            .onChange(of: profile) { _, _ in loadFields() }
        }
    }

    private var notificationStatusLabel: String {
        switch notificationService.authorizationStatus {
        case .authorized, .provisional, .ephemeral: return "Enabled"
        case .denied: return "Disabled in Settings"
        case .notDetermined: return "Not Configured"
        @unknown default: return "Unknown"
        }
    }

    private func loadFields() {
        fullName = profile.fullName
        jerseyNumber = profile.jerseyNumber
        position = profile.position
        phone = profile.phone
        availability = profile.availability
        availabilityNote = profile.availabilityNote
    }

    private func saveProfile() async {
        isSaving = true
        defer { isSaving = false }

        var updated = profile
        updated.fullName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.jerseyNumber = jerseyNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.position = position
        updated.phone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.availability = availability
        updated.availabilityNote = availabilityNote.trimmingCharacters(in: .whitespacesAndNewlines)

        await campService.updatePlayerProfile(updated)
        if profile.role == .player && profile.availability != availability {
            await campService.updateAvailability(
                for: updated,
                availability: availability,
                note: updated.availabilityNote
            )
        }
        savedBanner = true
    }
}


#Preview {
    ProfileView(profile: PreviewData.playerRuhan)
        .environmentObject(PreviewData.authService(signedInAs: PreviewData.playerRuhan))
        .environmentObject(PreviewData.campService())
        .environmentObject(PreviewData.notificationService())
}
