import Foundation
import Combine

@MainActor
final class WeatherViewModel: ObservableObject {
    @Published private(set) var weather: WeatherResponse?
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    private var requestID = UUID()

    func fetch(latitude: Double, longitude: Double) async {
        let id = UUID()
        requestID = id
        weather = nil
        errorMessage = nil
        isLoading = true
        defer {
            if requestID == id { isLoading = false }
        }

        do {
            let url = try WeatherAPI.forecastURL(latitude: latitude, longitude: longitude)
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                throw WeatherError.invalidResponse
            }
            let decoded = try JSONDecoder().decode(WeatherResponse.self, from: data)
            try Task.checkCancellation()
            guard requestID == id else { return }
            weather = decoded
        } catch {
            guard requestID == id, !Task.isCancelled else { return }
            errorMessage = error.localizedDescription
        }
    }
}
