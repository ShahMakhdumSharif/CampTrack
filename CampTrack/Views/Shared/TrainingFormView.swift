import SwiftUI

struct TrainingFormView: View {
    @ObservedObject var viewModel: ScheduleViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var draft: TrainingSession
    @State private var isSaving = false
    @State private var errorMessage = ""
    let isEditing: Bool
    let profile: UserProfile

    init(viewModel: ScheduleViewModel, session: TrainingSession, isEditing: Bool, profile: UserProfile) {
        self.viewModel = viewModel
        self._draft = State(initialValue: session)
        self.isEditing = isEditing
        self.profile = profile
    }

    var body: some View {
        NavigationStack {
            Form {
                TrainingSessionFields(draft: $draft)
                if !draft.isValid {
                    Section {
                        Text("Enter a title and venue. End time must be after start time.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                if !errorMessage.isEmpty {
                    Section { Text(errorMessage).foregroundStyle(CampTheme.danger) }
                }
                if isSaving {
                    Section { ProgressView("Saving session...") }
                }
            }
            .disabled(isSaving)
            .navigationTitle(isEditing ? "Edit Session" : "Add Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.disabled(isSaving)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        isSaving = true
                        errorMessage = ""
                        Task {
                            defer { isSaving = false }
                            do {
                                try await viewModel.save(draft, isEditing: isEditing, profile: profile)
                                dismiss()
                            } catch {
                                errorMessage = error.localizedDescription
                            }
                        }
                    }
                    .disabled(!draft.isValid || isSaving)
                }
            }
        }
        .interactiveDismissDisabled(isSaving)
        .tint(CampTheme.primary)
    }
}

// The parent owns @State; the child edits the same value through @Binding.
private struct TrainingSessionFields: View {
    @Binding var draft: TrainingSession

    var body: some View {
        Section("Training Information") {
            TextField("Session title", text: $draft.title)
            Picker("Training type", selection: $draft.trainingType) {
                ForEach(TrainingType.allCases) { type in
                    Text(type.rawValue).tag(type)
                }
            }
            TextField("Venue", text: $draft.venue)
        }
        Section("Date & Time") {
            DatePicker("Start", selection: $draft.date)
                .onChange(of: draft.date) { _, newDate in
                    if draft.endDate <= newDate {
                        draft.endDate = newDate.addingTimeInterval(3600)
                    }
                }
            DatePicker("End", selection: $draft.endDate, in: draft.date...)
        }
        Section("Instructions") {
            TextEditor(text: $draft.description).frame(minHeight: 90)
        }
    }
}


#Preview {
    TrainingFormView(
        viewModel: PreviewData.scheduleViewModel(),
        session: PreviewData.trainingSessions[0],
        isEditing: true,
        profile: PreviewData.coach
    )
}
