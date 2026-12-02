import SwiftUI

struct RootView: View {
    @EnvironmentObject private var authService: AuthService
    @EnvironmentObject private var campService: CampService
    @EnvironmentObject private var notificationService: NotificationService

    var body: some View {
        Group {
            if authService.isLoading && authService.currentUser != nil && authService.userProfile == nil {
                ProgressView("Loading CampTrack...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(CampTheme.background)
            } else if authService.currentUser == nil {
                AuthView()
            } else if let profile = authService.userProfile {
                MainTabView(profile: profile)
                    .task(id: profile.uid) {
                        campService.attachNotificationService(notificationService)
                        campService.startListening(for: profile.role)
                        await notificationService.requestAuthorization()
                        await notificationService.syncFCMToken(for: profile.uid)
                    }
            } else {
                CompleteProfileView()
            }
        }
    }
}

private struct MainTabView: View {
    let profile: UserProfile

    var body: some View {
        TabView {
            if profile.role == .coach {
                CoachDashboardView(coach: profile)
                    .tabItem {
                        Label("Dashboard", systemImage: "chart.bar.doc.horizontal.fill")
                    }

                PlayerRosterView()
                    .tabItem {
                        Label("Squad", systemImage: "person.3.fill")
                    }

                CoachQRGeneratorView()
                    .tabItem {
                        Label("QR Check-In", systemImage: "qrcode")
                    }

                NotificationsView(isCoach: true)
                    .tabItem {
                        Label("Updates", systemImage: "bell.badge.fill")
                    }

                ProfileView(profile: profile)
                    .tabItem {
                        Label("Profile", systemImage: "person.crop.circle")
                    }
            } else {
                PlayerHomeView(player: profile)
                    .tabItem {
                        Label("Camp", systemImage: "house.fill")
                    }

                PlayerCheckInView(player: profile)
                    .tabItem {
                        Label("Check In", systemImage: "qrcode.viewfinder")
                    }

                NotificationsView(isCoach: false)
                    .tabItem {
                        Label("Updates", systemImage: "bell.fill")
                    }

                ProfileView(profile: profile)
                    .tabItem {
                        Label("Profile", systemImage: "person.crop.circle")
                    }
            }
        }
        .tint(CampTheme.primary)
    }
}

private struct CompleteProfileView: View {
    @EnvironmentObject private var authService: AuthService
    @State private var fullName = ""
    @State private var role: UserRole = .player
    @State private var jerseyNumber = ""
    @State private var position = "Midfielder"
    @State private var phone = ""

    private let positions = ["Goalkeeper", "Defender", "Midfielder", "Forward"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Complete Your Profile") {
                    TextField("Full Name", text: $fullName)
                    Picker("Role", selection: $role) {
                        ForEach(UserRole.allCases) { item in
                            Text(item.displayName).tag(item)
                        }
                    }
                    if role == .player {
                        TextField("Jersey Number", text: $jerseyNumber)
                            .keyboardType(.numberPad)
                        Picker("Position", selection: $position) {
                            ForEach(positions, id: \.self) { pos in
                                Text(pos).tag(pos)
                            }
                        }
                    }
                    TextField("Phone (optional)", text: $phone)
                        .keyboardType(.phonePad)
                }

                Section {
                    Button("Save & Continue") {
                        Task {
                            await authService.createProfileIfMissing(
                                fullName: fullName,
                                role: role,
                                jerseyNumber: jerseyNumber,
                                position: position,
                                phone: phone
                            )
                        }
                    }
                    .disabled(fullName.trimmingCharacters(in: .whitespaces).isEmpty)

                    Button("Sign Out", role: .destructive) {
                        authService.signOut()
                    }
                }
            }
            .navigationTitle("Setup Profile")
        }
    }
}


#Preview {
    RootView()
        .environmentObject(PreviewData.authService())
        .environmentObject(PreviewData.campService())
        .environmentObject(PreviewData.notificationService())
}
