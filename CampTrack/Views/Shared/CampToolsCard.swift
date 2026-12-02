import SwiftUI

// Shared by the existing player home and coach dashboard.
struct CampToolsCard: View {
    let profile: UserProfile

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Training Tools").font(.headline)
            NavigationLink {
                TrainingScheduleView(profile: profile)
            } label: {
                toolRow(title: "Training Schedule", subtitle: profile.role == .coach
                        ? "Plan and manage sessions" : "View upcoming sessions", icon: "calendar")
            }
            Divider()
            NavigationLink {
                WeatherView(profile: profile)
            } label: {
                toolRow(
                    title: "Camp Weather",
                    subtitle: profile.role == .coach
                        ? "Check field weather to schedule sessions"
                        : "Current weather and 3-day outlook",
                    icon: "cloud.sun.fill"
                )
            }
        }
        .padding(16)
        .background(CampTheme.surface, in: RoundedRectangle(cornerRadius: 16))
    }

    private func toolRow(title: String, subtitle: String, icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(CampTheme.primary)
                .frame(width: 40, height: 40)
                .background(CampTheme.primary.opacity(0.10), in: RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
        }
        .contentShape(Rectangle())
    }
}


#Preview {
    NavigationStack {
        CampToolsCard(profile: PreviewData.coach)
            .padding()
            .background(CampTheme.background)
    }
    .environmentObject(PreviewData.campService())
}
