import Foundation

enum WeatherAPI {
    static func forecastURL(latitude: Double, longitude: Double) throws -> URL {
        guard latitude.isFinite, longitude.isFinite,
              (-90...90).contains(latitude), (-180...180).contains(longitude) else {
            throw WeatherError.invalidCoordinates
        }
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.open-meteo.com"
        components.path = "/v1/forecast"
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code"),
            URLQueryItem(name: "daily", value: "temperature_2m_max,temperature_2m_min,precipitation_probability_max,weather_code"),
            URLQueryItem(name: "temperature_unit", value: "celsius"),
            URLQueryItem(name: "wind_speed_unit", value: "kmh"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "forecast_days", value: "3")
        ]
        guard let url = components.url else { throw WeatherError.invalidCoordinates }
        return url
    }
}

enum WeatherError: LocalizedError {
    case invalidCoordinates, invalidResponse

    var errorDescription: String? {
        switch self {
        case .invalidCoordinates: return "Set valid camp venue coordinates in Camp Settings."
        case .invalidResponse: return "The weather service is unavailable. Please try again."
        }
    }
}
