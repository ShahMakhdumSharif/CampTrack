import SwiftUI

struct CoachDashboardView: View {
    @EnvironmentObject private var campService: CampService
    let coach: UserProfile

    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    readinessBanner
                    kpiGrid
                    liveFeedSection
                }
                .padding(16)
            }
            .background(CampTheme.background)
            .navigationTitle("Coach Dashboard")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                CampSettingsView()
            }
        }
    }

    private var readinessBanner: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(campService.campConfig.campName)
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text("\(campService.campConfig.tournamentName) • \(campService.campConfig.venueName)")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
                VStack(alignment: .trailing) {
                    Text("\(campService.campConfig.daysUntilTournament)d")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    Text("to kickoff")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.8))
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Squad Readiness")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.9))
                    Spacer()
                    Text("\(Int(campService.readinessPercentage * 100))%")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                }

                ProgressView(value: campService.readinessPercentage)
                    .tint(.white)
                    .background(.white.opacity(0.25))
                    .clipShape(Capsule())
            }
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [CampTheme.primary, CampTheme.primary.opacity(0.78)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var kpiGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            StatCard(
                title: "Arrived at Camp",
                value: "\(campService.arrivedCount)/\(campService.players.count)",
                subtitle: "Total squad",
                systemImage: "figure.walk.arrival",
                color: CampTheme.primary
            )
            StatCard(
                title: "Checked In Today",
                value: "\(campService.checkedInTodayCount)",
                subtitle: campService.campConfig.activeSessionName,
                systemImage: "qrcode.viewfinder",
                color: CampTheme.accent
            )
            StatCard(
                title: "Available",
                value: "\(campService.availableCount)",
                subtitle: "Cleared for training",
                systemImage: "checkmark.seal.fill",
                color: CampTheme.accent
            )
            StatCard(
                title: "Limited / Injured",
                value: "\(campService.limitedOrInjuredCount)",
                subtitle: "Needs monitoring",
                systemImage: "cross.case.fill",
                color: campService.limitedOrInjuredCount > 0 ? CampTheme.warning : .secondary
            )
        }
    }

    private var liveFeedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Live Arrival & Attendance Feed")
                    .font(.headline)
                Spacer()
                Text("Real-time")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(CampTheme.accent)
            }

            if campService.todayRecords.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "clock.badge.questionmark")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text("No check-ins recorded today yet.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("Display the Camp QR code so players can scan and verify their arrival.")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(24)
                .background(CampTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                ForEach(campService.todayRecords.prefix(15)) { record in
                    HStack(spacing: 12) {
                        AvatarView(
                            initials: String(record.playerName.prefix(2)).uppercased(),
                            color: CampTheme.color(for: record.status),
                            size: 40
                        )

                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(record.playerName)
                                    .font(.subheadline.weight(.semibold))
                                if !record.jerseyNumber.isEmpty {
                                    Text("#\(record.jerseyNumber)")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Text("\(record.sessionName) • \(record.checkInMethod.displayName)")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            HStack(spacing: 6) {
                                StatusBadge(
                                    text: record.status.displayName,
                                    color: CampTheme.color(for: record.status)
                                )
                                LocationBadge(
                                    verified: record.locationVerified,
                                    distanceMeters: record.distanceMeters
                                )
                            }
                        }

                        Spacer()

                        Text(record.timestamp, style: .time)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .padding(12)
                    .background(CampTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
    }
}
