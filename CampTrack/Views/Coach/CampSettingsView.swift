import SwiftUI
import CoreLocation
import MapKit

struct CampSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var campService: CampService

    @State private var campName = ""
    @State private var tournamentName = ""
    @State private var tournamentDate = Date()
    @State private var venueName = ""
    @State private var latitudeText = ""
    @State private var longitudeText = ""
    @State private var showingMapPicker = false

    private var currentCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(
            latitude: Double(latitudeText) ?? campService.campConfig.latitude,
            longitude: Double(longitudeText) ?? campService.campConfig.longitude
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Camp & Tournament") {
                    TextField("Camp Name", text: $campName)
                    TextField("Tournament Name", text: $tournamentName)
                    DatePicker("Tournament Start", selection: $tournamentDate, displayedComponents: .date)
                }

                Section("Camp Venue") {
                    Map(initialPosition: .region(MKCoordinateRegion(
                        center: currentCoordinate,
                        span: MKCoordinateSpan(latitudeDelta: 0.015, longitudeDelta: 0.015)
                    ))) {
                        Marker(venueName.isEmpty ? "Camp Venue" : venueName, coordinate: currentCoordinate)
                            .tint(CampTheme.primary)
                    }
                    .id("\(currentCoordinate.latitude),\(currentCoordinate.longitude)")
                    .frame(height: 160)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .allowsHitTesting(false)
                    .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                    .onTapGesture { showingMapPicker = true }

                    Button {
                        showingMapPicker = true
                    } label: {
                        Label("Pick Venue on Map", systemImage: "map.fill")
                    }

                    TextField("Venue Name", text: $venueName)
                    HStack {
                        Text("Latitude")
                        Spacer()
                        TextField("22.8997", text: $latitudeText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text("Longitude")
                        Spacer()
                        TextField("89.5026", text: $longitudeText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
            }
            .navigationTitle("Camp Settings")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingMapPicker) {
                MapLocationPickerView(
                    title: "Pick Camp Venue",
                    initialCoordinate: currentCoordinate,
                    initialName: venueName
                ) { picked in
                    if !picked.name.hasPrefix("Pinned (") {
                        venueName = picked.name
                    }
                    latitudeText = String(format: "%.6f", picked.latitude)
                    longitudeText = String(format: "%.6f", picked.longitude)
                }
            }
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
            }
        }
    }
}


#Preview {
    CampSettingsView()
        .environmentObject(PreviewData.campService())
}
