import SwiftUI
import MapKit

struct MapPickedLocation: Equatable {
    let name: String
    let latitude: Double
    let longitude: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

struct MapLocationPickerView: View {
    @Environment(\.dismiss) private var dismiss

    let title: String
    let initialCoordinate: CLLocationCoordinate2D
    let initialName: String
    let onSelect: (MapPickedLocation) -> Void

    @State private var selectedCoordinate: CLLocationCoordinate2D
    @State private var selectedName: String
    @State private var cameraPosition: MapCameraPosition
    @State private var searchText = ""
    @State private var searchResults: [MKMapItem] = []
    @State private var isSearching = false
    @State private var searchError: String?

    init(
        title: String = "Pick Location",
        initialCoordinate: CLLocationCoordinate2D,
        initialName: String = "",
        onSelect: @escaping (MapPickedLocation) -> Void
    ) {
        self.title = title
        self.initialCoordinate = initialCoordinate
        self.initialName = initialName
        self.onSelect = onSelect
        _selectedCoordinate = State(initialValue: initialCoordinate)
        _selectedName = State(initialValue: initialName)
        _cameraPosition = State(initialValue: .region(
            MKCoordinateRegion(
                center: initialCoordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
            )
        ))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchBar

                if !searchResults.isEmpty {
                    List(searchResults, id: \.self) { item in
                        Button {
                            selectMapItem(item)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name ?? "Selected Place")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                if let subtitle = formattedAddress(for: item) {
                                    Text(subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                    .frame(maxHeight: 200)
                }

                MapReader { proxy in
                    Map(position: $cameraPosition) {
                        Marker(
                            selectedName.isEmpty ? "Selected Location" : selectedName,
                            coordinate: selectedCoordinate
                        )
                        .tint(CampTheme.primary)
                    }
                    .mapControls {
                        MapCompass()
                        MapScaleView()
                    }
                    .onTapGesture { point in
                        if let coordinate = proxy.convert(point, from: .local) {
                            selectedCoordinate = coordinate
                            selectedName = String(format: "Pinned (%.4f, %.4f)", coordinate.latitude, coordinate.longitude)
                            searchResults = []
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "mappin.circle.fill")
                            .foregroundStyle(CampTheme.primary)
                        Text(selectedName.isEmpty ? "Tap anywhere on the map or search above" : selectedName)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                        Spacer()
                    }
                    Text(String(format: "Lat: %.5f, Lon: %.5f — tap map to move pin", selectedCoordinate.latitude, selectedCoordinate.longitude))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let searchError {
                        Text(searchError)
                            .font(.caption)
                            .foregroundStyle(CampTheme.danger)
                    }
                }
                .padding(14)
                .background(CampTheme.surface)
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Use Location") {
                        let name = selectedName.isEmpty
                            ? String(format: "%.4f, %.4f", selectedCoordinate.latitude, selectedCoordinate.longitude)
                            : selectedName
                        onSelect(MapPickedLocation(
                            name: name,
                            latitude: selectedCoordinate.latitude,
                            longitude: selectedCoordinate.longitude
                        ))
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search city, stadium, or address...", text: $searchText)
                    .textInputAutocapitalization(.words)
                    .submitLabel(.search)
                    .onSubmit {
                        Task { await performSearch() }
                    }
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                        searchResults = []
                        searchError = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(10)
            .background(CampTheme.background, in: RoundedRectangle(cornerRadius: 10))

            Button {
                Task { await performSearch() }
            } label: {
                if isSearching {
                    ProgressView()
                        .frame(width: 20, height: 20)
                } else {
                    Text("Search")
                        .font(.subheadline.weight(.semibold))
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(CampTheme.primary)
            .disabled(searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSearching)
        }
        .padding(12)
        .background(CampTheme.surface)
    }

    private func performSearch() async {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }
        isSearching = true
        searchError = nil
        defer { isSearching = false }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        let search = MKLocalSearch(request: request)
        do {
            let response = try await search.start()
            searchResults = response.mapItems
            if response.mapItems.isEmpty {
                searchError = "No places found for \"\(query)\"."
            }
        } catch {
            searchError = "Search failed: \(error.localizedDescription)"
        }
    }

    private func selectMapItem(_ item: MKMapItem) {
        let coordinate = item.location.coordinate
        selectedCoordinate = coordinate
        selectedName = item.name ?? formattedAddress(for: item) ?? "Selected Location"
        searchResults = []
        searchError = nil
        withAnimation {
            cameraPosition = .region(
                MKCoordinateRegion(
                    center: coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.03, longitudeDelta: 0.03)
                )
            )
        }
    }

    private func formattedAddress(for item: MKMapItem) -> String? {
        item.address?.shortAddress ?? item.address?.fullAddress
    }
}


#Preview {
    MapLocationPickerView(
        title: "Pick Weather Location",
        initialCoordinate: PreviewData.kuetCoordinate,
        initialName: "Central Field, KUET"
    ) { _ in }
}
