import SwiftUI
import CoreLocation
import MapKit

struct WeatherView: View {
    @EnvironmentObject private var campService: CampService
    @StateObject private var viewModel = WeatherViewModel()

    let profile: UserProfile?

    @State private var customMapLocation: MapPickedLocation?
    @State private var showingMapPicker = false
    @State private var refreshCount = 0

    init(profile: UserProfile? = nil) {
        self.profile = profile
    }

    private var activeCoordinate: CLLocationCoordinate2D {
        if let picked = customMapLocation {
            return picked.coordinate
        }
        return campService.campConfig.venueCoordinate
    }

    private var requestKey: String {
        "\(activeCoordinate.latitude),\(activeCoordinate.longitude),\(refreshCount)"
    }

    private var locationTitle: String {
        customMapLocation?.name ?? campService.campConfig.venueName
    }

    private var locationSubtitle: String {
        String(format: "%.4f° N, %.4f° E", activeCoordinate.latitude, activeCoordinate.longitude)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 4) {
                        Label(locationTitle, systemImage: "mappin.and.ellipse")
                            .font(.headline).foregroundStyle(CampTheme.primary)
                        Text(locationSubtitle)
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if customMapLocation != nil {
                        Button("Reset to Field") {
                            customMapLocation = nil
                        }
                        .font(.caption.weight(.semibold))
                        .buttonStyle(.bordered)
                    }
                    Button {
                        showingMapPicker = true
                    } label: {
                        Label("Map", systemImage: "map")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .tint(CampTheme.primary)
                }

                Map(initialPosition: .region(MKCoordinateRegion(
                    center: activeCoordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.015, longitudeDelta: 0.015)
                ))) {
                    Marker(locationTitle, coordinate: activeCoordinate)
                        .tint(CampTheme.primary)
                }
                .id("\(activeCoordinate.latitude),\(activeCoordinate.longitude)")
                .frame(height: 140)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .allowsHitTesting(false)
                .onTapGesture { showingMapPicker = true }

                if let profile, profile.role == .coach {
                    NavigationLink {
                        TrainingScheduleView(profile: profile)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "calendar.badge.clock")
                                .font(.title3)
                                .foregroundStyle(.white)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Decide Session Start Time")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Text("Open Training Schedule to add or adjust sessions based on weather")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.85))
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                        }
                        .padding(14)
                        .background(CampTheme.accent, in: RoundedRectangle(cornerRadius: 14))
                    }
                }

                if viewModel.isLoading {
                    ProgressView("Fetching forecast...")
                        .frame(maxWidth: .infinity).padding(32)
                } else if let error = viewModel.errorMessage {
                    VStack(spacing: 12) {
                        Image(systemName: "cloud.slash.fill").font(.largeTitle)
                        Text(error).multilineTextAlignment(.center)
                        Button("Try Again") { refreshCount += 1 }
                            .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity).padding(24)
                    .background(CampTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                } else if let weather = viewModel.weather {
                    CurrentWeatherCard(weather: weather)
                    TrainingForecastCard(forecasts: weather.daily.forecasts)
                    if let attribution = URL(string: "https://open-meteo.com/") {
                        Link("Weather data by Open-Meteo", destination: attribution).font(.caption)
                    }
                    Text("Forecasts are estimates, not a safety clearance. Check local conditions and official warnings before outdoor training.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(16)
        }
        .background(CampTheme.background)
        .navigationTitle("Camp Weather")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { refreshCount += 1 } label: {
                    Label("Refresh Forecast", systemImage: "arrow.clockwise")
                }
                .disabled(viewModel.isLoading)
            }
        }
        .sheet(isPresented: $showingMapPicker) {
            MapLocationPickerView(
                title: "Pick Weather Location",
                initialCoordinate: activeCoordinate,
                initialName: locationTitle
            ) { picked in
                customMapLocation = picked
            }
        }
        .task(id: requestKey) {
            await viewModel.fetch(
                latitude: activeCoordinate.latitude,
                longitude: activeCoordinate.longitude
            )
        }
    }
}

private struct CurrentWeatherCard: View {
    let weather: WeatherResponse

    var body: some View {
        let condition = WeatherCondition.from(code: weather.current.weatherCode)
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 16) {
                Image(systemName: condition.icon)
                    .font(.system(size: 44)).foregroundStyle(.white)
                VStack(alignment: .leading, spacing: 4) {
                    Text(weatherValue(weather.current.temperature, unit: "°C"))
                        .font(.largeTitle.bold())
                    Text(condition.title).font(.headline)
                }
                Spacer()
            }
            HStack {
                Label(weatherValue(weather.current.humidity, unit: "%"), systemImage: "humidity.fill")
                Spacer()
                Label(weatherValue(weather.current.windSpeed, unit: " km/h"), systemImage: "wind")
            }
            .font(.subheadline)
            Text("Local forecast time: \(weather.current.time.replacingOccurrences(of: "T", with: " ")) (\(weather.timezone))")
                .font(.caption).foregroundStyle(.white.opacity(0.85))
        }
        .padding(16)
        .foregroundStyle(.white)
        .background(CampTheme.primary.gradient, in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct TrainingForecastCard: View {
    let forecasts: [DailyForecast]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("3-Day Training Outlook").font(.headline)
            if forecasts.isEmpty {
                Text("Daily forecast unavailable.").foregroundStyle(.secondary)
            }
            ForEach(forecasts) { day in
                let condition = WeatherCondition.from(code: day.weatherCode)
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: condition.icon)
                            .foregroundStyle(CampTheme.primary).frame(width: 30)
                        VStack(alignment: .leading) {
                            Text(day.date).font(.subheadline.weight(.semibold))
                            Text(condition.title).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("\(weatherValue(day.low, unit: "°")) / \(weatherValue(day.high, unit: "°"))")
                            .font(.subheadline.weight(.semibold))
                    }
                    Label("Rain chance: \(weatherValue(day.rainChance, unit: "%"))", systemImage: "drop.fill")
                        .font(.caption).foregroundStyle(.secondary)
                    outlook(for: day)
                }
                .padding(.vertical, 5)
                if day.id != forecasts.last?.id { Divider() }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CampTheme.surface, in: RoundedRectangle(cornerRadius: 16))
    }

    private func outlook(for day: DailyForecast) -> some View {
        let thunderstorm = [95, 96, 99].contains(day.weatherCode ?? -1)
        let label: String
        let color: Color
        if thunderstorm {
            label = "Thunderstorm risk — review training plans"
            color = CampTheme.danger
        } else if let high = day.high, high >= 35 {
            label = "High heat — consider a cooler time"
            color = CampTheme.warning
        } else if let rain = day.rainChance, let _ = day.weatherCode {
            label = rain >= 60 ? "Rain likely — consider indoor training" :
                (rain >= 30 ? "Possible rain — monitor conditions" : "Low rain chance — review local conditions")
            color = rain >= 30 ? CampTheme.warning : CampTheme.accent
        } else {
            label = "Limited forecast information"
            color = .secondary
        }
        return StatusBadge(text: label, color: color)
    }
}

private func weatherValue(_ value: Double?, unit: String) -> String {
    guard let value, value.isFinite else { return "—" }
    return String(format: "%.0f", value) + unit
}


#Preview {
    NavigationStack {
        WeatherView(profile: PreviewData.coach)
    }
    .environmentObject(PreviewData.campService())
}
