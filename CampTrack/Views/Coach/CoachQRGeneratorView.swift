import SwiftUI

struct CoachQRGeneratorView: View {
    @EnvironmentObject private var campService: CampService

    @State private var sessionName = ""
    @State private var copiedToken = false

    private let presetSessions = [
        "Camp Arrival & Morning Check-In",
        "Morning Conditioning",
        "Afternoon Tactical Session",
        "Evening Recovery & Briefing"
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    VStack(spacing: 12) {
                        Text(campService.campConfig.activeSessionName)
                            .font(.headline)
                            .multilineTextAlignment(.center)

                        if let qrImage {
                            Image(uiImage: qrImage)
                                .interpolation(.none)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 220, height: 220)
                                .padding(16)
                                .background(Color.white)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
                        }

                        HStack(spacing: 8) {
                            Text("Code: \(campService.campConfig.activeQRToken)")
                                .font(.system(.subheadline, design: .monospaced).weight(.semibold))
                            Button {
                                UIPasteboard.general.string = campService.campConfig.activeQRToken
                                copiedToken = true
                            } label: {
                                Image(systemName: copiedToken ? "checkmark.circle.fill" : "doc.on.doc")
                                    .foregroundStyle(copiedToken ? CampTheme.accent : CampTheme.primary)
                            }
                        }

                        Text("Venue: \(campService.campConfig.venueName)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity)
                    .background(CampTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Session Setup")
                            .font(.headline)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(presetSessions, id: \.self) { preset in
                                    Button(preset) {
                                        sessionName = preset
                                    }
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(sessionName == preset ? CampTheme.primary : Color(.tertiarySystemFill))
                                    .foregroundStyle(sessionName == preset ? .white : .primary)
                                    .clipShape(Capsule())
                                }
                            }
                        }

                        TextField("Custom Session Name", text: $sessionName)
                            .textFieldStyle(.roundedBorder)

                        Button {
                            copiedToken = false
                            Task {
                                await campService.regenerateQRToken(sessionName: sessionName)
                            }
                        } label: {
                            Label("Generate New QR Token", systemImage: "arrow.triangle.2.circlepath")
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(CampTheme.primary)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                    .padding(16)
                    .background(CampTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .padding(16)
            }
            .background(CampTheme.background)
            .navigationTitle("Camp QR Check-In")
            .onAppear {
                if sessionName.isEmpty {
                    sessionName = campService.campConfig.activeSessionName
                }
            }
        }
    }

    private var qrImage: UIImage? {
        let payload = QRPayload(
            token: campService.campConfig.activeQRToken,
            sessionName: campService.campConfig.activeSessionName,
            campName: campService.campConfig.campName
        )
        let encoded = QRCodeGenerator.encodePayload(payload)
        return QRCodeGenerator.generateImage(from: encoded, size: 240)
    }
}


#Preview {
    CoachQRGeneratorView()
        .environmentObject(PreviewData.campService())
}
