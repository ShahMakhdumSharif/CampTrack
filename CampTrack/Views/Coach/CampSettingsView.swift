import SwiftUI
import CoreLocation

struct CampSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var campService: CampService
    @EnvironmentObject private var locationService: LocationService

    @State private var campName = ""
    @State private var tournamentName = ""
    @State private var tournamentDate = Date()
    @State private var venueName = ""
    @State private var latitudeText = ""
    @State private var longitudeText = ""
    @State private var radiusMeters: Double = 500
    @State private var isLocating = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Camp & Tournament") {
                    TextField("Camp Name", text: $campName)
                    TextField("Tournament Name", text: $tournamentName)
                    DatePicker("Tournament Start", selection: $tournamentDate, displayedComponents: .date)
                }

                Section("Venue Geofence") {
                    TextField("Venue Name", text: $venueName)
                    HStack {
                        Text("Latitude")
                        Spacer()
                        TextField("0.0000", text: $latitudeText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text("Longitude")
                        Spacer()
                        TextField("0.0000", text: $longitudeText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }

                    Button {
                        Task {
                            isLocating = true
                            defer { isLocating = false }
                            if let loc = await locationService.refreshLocation() {
                                latitudeText = String(format: "%.6f", loc.coordinate.latitude)
                                longitudeText = String(format: "%.6f", loc.coordinate.longitude)
                            }
                        }
                    } label: {
                        HStack {
                            Label("Use Current Location", systemImage: "location.fill")
                            Spacer()
                            if isLocating { ProgressView() }
                        }
                    }

                    VStack(alignment: .leading) {
                        HStack {
                            Text("Allowed Radius")
                            Spacer()
                            Text("\(Int(radiusMeters)) m")
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $radiusMeters, in: 100...2000, step: 50)
                    }
                }
            }
            .navigationTitle("Camp Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            var updated = campService.campConfig
                            updated.campName = campName
                            updated.tournamentName = tournamentName
                            updated.tournamentStartDate = tournamentDate
                            updated.venueName = venueName
                            updated.latitude = Double(latitudeText) ?? updated.latitude
                            updated.longitude = Double(longitudeText) ?? updated.longitude
                            updated.allowedRadiusMeters = radiusMeters
                            await campService.updateCampConfig(updated)
                            dismiss()
                        }
                    }
                }
            }
            .onAppear {
                let config = campService.campConfig
                campName = config.campName
                tournamentName = config.tournamentName
                tournamentDate = config.tournamentStartDate
                venueName = config.venueName
                latitudeText = String(format: "%.6f", config.latitude)
                longitudeText = String(format: "%.6f", config.longitude)
                radiusMeters = config.allowedRadiusMeters
            }
        }
    }
}
