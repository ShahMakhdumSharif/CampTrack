import SwiftUI

struct PlayerCheckInView: View {
    @EnvironmentObject private var campService: CampService

    let player: UserProfile

    @State private var manualCode = ""
    @State private var checkInNote = ""
    @State private var showScanner = false
    @State private var isSubmitting = false
    @State private var statusMessage: String?
    @State private var isError = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    qrScannerCard
                    manualEntryCard

                    if let statusMessage {
                        HStack(spacing: 8) {
                            Image(systemName: isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                            Text(statusMessage)
                                .font(.footnote.weight(.medium))
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background((isError ? CampTheme.danger : CampTheme.accent).opacity(0.14))
                        .foregroundStyle(isError ? CampTheme.danger : CampTheme.accent)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
                .padding(16)
            }
            .background(CampTheme.background)
            .navigationTitle("Arrival Check-In")
            .sheet(isPresented: $showScanner) {
                NavigationStack {
                    QRScannerView { scanned in
                        showScanner = false
                        Task {
                            await performCheckIn(code: scanned, method: .qr)
                        }
                    } onError: { message in
                        showScanner = false
                        statusMessage = message
                        isError = true
                    }
                    .ignoresSafeArea()
                    .navigationTitle("Scan Camp QR")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close") { showScanner = false }
                        }
                    }
                }
            }
        }
    }

    private var qrScannerCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "qrcode.viewfinder")
                .font(.system(size: 44))
                .foregroundStyle(CampTheme.primary)

            Text(campService.campConfig.activeSessionName)
                .font(.headline)
                .multilineTextAlignment(.center)

            Label(campService.campConfig.venueName, systemImage: "mappin.and.ellipse")
                .font(.caption.weight(.medium))
                .foregroundStyle(CampTheme.primary)

            Text("Scan the QR code displayed by your coach to update your attendance.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                showScanner = true
            } label: {
                Label("Scan Camp QR Code", systemImage: "camera.fill")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(CampTheme.primary)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .disabled(isSubmitting)
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(CampTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var manualEntryCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Manual Check-In Code")
                .font(.subheadline.weight(.semibold))

            TextField("Enter Camp Code (e.g. CAMP-2026-ARRIVAL)", text: $manualCode)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)

            TextField("Optional note (e.g. arrived at gate B)", text: $checkInNote)
                .textFieldStyle(.roundedBorder)

            Button {
                Task {
                    await performCheckIn(code: manualCode, method: .manualCode)
                }
            } label: {
                HStack {
                    Spacer()
                    if isSubmitting {
                        ProgressView()
                    } else {
                        Text("Check In")
                            .fontWeight(.semibold)
                    }
                    Spacer()
                }
                .padding(.vertical, 12)
                .background(manualCode.trimmingCharacters(in: .whitespaces).isEmpty ? Color.gray.opacity(0.35) : CampTheme.accent)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .disabled(manualCode.trimmingCharacters(in: .whitespaces).isEmpty || isSubmitting)
        }
        .padding(16)
        .background(CampTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func performCheckIn(code: String, method: CheckInMethod) async {
        isSubmitting = true
        statusMessage = nil
        isError = false
        defer { isSubmitting = false }

        do {
            let record = try await campService.submitQRCheckIn(
                player: player,
                scannedValue: code,
                method: method,
                note: checkInNote
            )
            manualCode = ""
            checkInNote = ""
            statusMessage = "Attendance updated for \(record.sessionName)."
            isError = false
        } catch {
            statusMessage = error.localizedDescription
            isError = true
        }
    }
}


#Preview {
    PlayerCheckInView(player: PreviewData.playerRuhan)
        .environmentObject(PreviewData.campService())
}
