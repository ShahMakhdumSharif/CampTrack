import SwiftUI

struct NotificationsView: View {
    @EnvironmentObject private var campService: CampService
    let isCoach: Bool

    @State private var showComposer = false
    @State private var titleText = ""
    @State private var bodyText = ""

    var body: some View {
        NavigationStack {
            List {
                if campService.notifications.isEmpty {
                    ContentUnavailableView(
                        "No Updates Yet",
                        systemImage: "bell.slash",
                        description: Text("Player arrivals, QR check-ins, and coach announcements will appear here in real time.")
                    )
                } else {
                    ForEach(campService.notifications) { item in
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: item.type.systemImage)
                                .font(.title3)
                                .foregroundStyle(color(for: item.type))
                                .frame(width: 32, height: 32)
                                .background(color(for: item.type).opacity(0.12))
                                .clipShape(Circle())

                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(item.title)
                                        .font(.subheadline.weight(.semibold))
                                    Spacer()
                                    Text(item.createdAt, style: .relative)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Text(item.body)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Camp Updates")
            .toolbar {
                if isCoach {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showComposer = true
                        } label: {
                            Label("Announce", systemImage: "megaphone.fill")
                        }
                    }
                }
            }
            .sheet(isPresented: $showComposer) {
                NavigationStack {
                    Form {
                        Section("Broadcast to Camp") {
                            TextField("Title (e.g., Bus Departure)", text: $titleText)
                            TextField("Message", text: $bodyText, axis: .vertical)
                                .lineLimit(3...6)
                        }
                    }
                    .navigationTitle("New Announcement")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { showComposer = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Send") {
                                let title = titleText.trimmingCharacters(in: .whitespacesAndNewlines)
                                let body = bodyText.trimmingCharacters(in: .whitespacesAndNewlines)
                                Task {
                                    await campService.postNotification(
                                        title: title,
                                        body: body,
                                        type: .announcement
                                    )
                                    titleText = ""
                                    bodyText = ""
                                    showComposer = false
                                }
                            }
                            .disabled(titleText.trimmingCharacters(in: .whitespaces).isEmpty ||
                                      bodyText.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                    }
                }
            }
        }
    }

    private func color(for type: CampNotificationType) -> Color {
        switch type {
        case .arrival: return CampTheme.accent
        case .attendance: return CampTheme.primary
        case .availability: return CampTheme.warning
        case .announcement: return .purple
        }
    }
}


#Preview {
    NotificationsView(isCoach: true)
        .environmentObject(PreviewData.campService())
}
