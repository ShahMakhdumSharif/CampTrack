import SwiftUI

struct TrainingScheduleView: View {
    @EnvironmentObject private var campService: CampService
    @StateObject private var viewModel = ScheduleViewModel()
    @State private var showAdd = false
    @State private var showPast = false
    let profile: UserProfile

    private var visibleSessions: [TrainingSession] {
        let now = Date()
        return viewModel.sessions.filter { showPast || $0.endDate >= now }
    }

    var body: some View {
        List {
            Section {
                Toggle("Include past sessions", isOn: $showPast)
            }
            if viewModel.isLoading {
                Section { ProgressView("Loading schedule...") }
            }
            if let error = viewModel.errorMessage {
                Section {
                    Text(error).font(.footnote).foregroundStyle(CampTheme.danger)
                    Button("Retry") { viewModel.startListening() }
                }
            }
            Section("Training Sessions") {
                if visibleSessions.isEmpty && !viewModel.isLoading && viewModel.errorMessage == nil {
                    ContentUnavailableView("No Sessions", systemImage: "calendar",
                        description: Text(profile.role == .coach
                            ? "Add a session to share with your squad."
                            : "Your coach has not scheduled any sessions."))
                }
                ForEach(visibleSessions) { session in
                    NavigationLink {
                        TrainingDetailView(viewModel: viewModel, sessionID: session.id, profile: profile)
                    } label: {
                        TrainingSessionRow(session: session)
                    }
                }
            }
        }
        .navigationTitle("Training Schedule")
        .scrollContentBackground(.hidden)
        .background(CampTheme.background)
        .toolbar {
            if profile.role == .coach {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAdd = true } label: {
                        Label("Add Session", systemImage: "plus.circle.fill")
                    }
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            TrainingFormView(viewModel: viewModel,
                session: .draft(venue: campService.campConfig.venueName, coachID: profile.uid),
                isEditing: false, profile: profile)
        }
    }
}

private struct TrainingSessionRow: View {
    let session: TrainingSession

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "sportscourt.fill")
                .font(.title2)
                .foregroundStyle(CampTheme.primary)
                .frame(width: 44, height: 44)
                .background(CampTheme.primary.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 5) {
                Text(session.title).font(.headline)
                Text(session.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.subheadline)
                Label(session.venue, systemImage: "mappin.and.ellipse")
                    .font(.caption).foregroundStyle(.secondary)
                StatusBadge(text: session.trainingType.rawValue, color: CampTheme.primary)
            }
        }
        .padding(.vertical, 6)
    }
}

struct TrainingDetailView: View {
    @ObservedObject var viewModel: ScheduleViewModel
    @Environment(\.dismiss) private var dismiss
    let sessionID: String
    let profile: UserProfile
    @State private var showEdit = false
    @State private var confirmDelete = false
    @State private var isDeleting = false
    @State private var errorMessage = ""

    private var session: TrainingSession? {
        viewModel.sessions.first { $0.id == sessionID }
    }

    var body: some View {
        Group {
            if let session {
                List {
                    Section("Session Details") {
                        Text(session.title).font(.title2.bold())
                        StatusBadge(text: session.trainingType.rawValue, color: CampTheme.primary)
                        LabeledContent("Date", value: viewModel.dayLabel(for: session.date))
                        LabeledContent("Start", value: session.date.formatted(date: .abbreviated, time: .shortened))
                        LabeledContent("End", value: session.endDate.formatted(date: .abbreviated, time: .shortened))
                        LabeledContent("Venue", value: session.venue)
                    }
                    Section("Instructions") {
                        Text(session.description.isEmpty ? "No additional instructions." : session.description)
                    }
                    if profile.role == .coach {
                        Section {
                            Button("Edit Session") { showEdit = true }
                            Button("Delete Session", role: .destructive) { confirmDelete = true }
                        }
                        .disabled(isDeleting)
                    }
                    if !errorMessage.isEmpty {
                        Section { Text(errorMessage).foregroundStyle(CampTheme.danger) }
                    }
                }
                .sheet(isPresented: $showEdit) {
                    TrainingFormView(viewModel: viewModel, session: session,
                                     isEditing: true, profile: profile)
                }
                .confirmationDialog("Delete this training session?", isPresented: $confirmDelete,
                                    titleVisibility: .visible) {
                    Button("Delete", role: .destructive) {
                        isDeleting = true
                        Task {
                            defer { isDeleting = false }
                            do {
                                try await viewModel.delete(session, profile: profile)
                                dismiss()
                            } catch {
                                errorMessage = error.localizedDescription
                            }
                        }
                    }
                    Button("Cancel", role: .cancel) { }
                } message: {
                    Text("It will be removed from the squad's schedule.")
                }
            } else {
                ContentUnavailableView("Session Unavailable", systemImage: "calendar.badge.exclamationmark",
                    description: Text("This session may have been removed by a coach."))
            }
        }
        .navigationTitle("Session Details")
        .navigationBarTitleDisplayMode(.inline)
    }
}


#Preview("Schedule") {
    NavigationStack {
        TrainingScheduleView(profile: PreviewData.coach)
    }
    .environmentObject(PreviewData.campService())
}

#Preview("Session Details") {
    NavigationStack {
        TrainingDetailView(
            viewModel: PreviewData.scheduleViewModel(),
            sessionID: PreviewData.trainingSessions[0].id,
            profile: PreviewData.coach
        )
    }
}
