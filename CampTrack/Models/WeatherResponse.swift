import Foundation

// The keys match Open-Meteo's JSON response.
struct WeatherResponse: Decodable {
    let timezone: String
    let current: CurrentWeather
    let daily: DailyWeather
}

struct CurrentWeather: Decodable {
    let time: String
    let temperature: Double?
    let humidity: Double?
    let windSpeed: Double?
    let weatherCode: Int?

    enum CodingKeys: String, CodingKey {
        case time
        case temperature = "temperature_2m"
        case humidity = "relative_humidity_2m"
        case windSpeed = "wind_speed_10m"
        case weatherCode = "weather_code"
    }
}

struct DailyWeather: Decodable {
    let time: [String]
    let high: [Double?]
    let low: [Double?]
    let rainChance: [Double?]
    let weatherCode: [Int?]

    enum CodingKeys: String, CodingKey {
        case time
        case high = "temperature_2m_max"
        case low = "temperature_2m_min"
        case rainChance = "precipitation_probability_max"
        case weatherCode = "weather_code"
    }

    var forecasts: [DailyForecast] {
        // Each date corresponds to the same index in the other JSON arrays.
        time.indices.map { index in
            DailyForecast(date: time[index],
                high: high.indices.contains(index) ? high[index] : nil,
                low: low.indices.contains(index) ? low[index] : nil,
                rainChance: rainChance.indices.contains(index) ? rainChance[index] : nil,
                weatherCode: weatherCode.indices.contains(index) ? weatherCode[index] : nil)
        }
    }
}

struct DailyForecast: Identifiable {
    let date: String
    let high: Double?
    let low: Double?
    let rainChance: Double?
    let weatherCode: Int?
    var id: String { date }
}

struct WeatherCondition {
    let title: String
    let icon: String

    static func from(code: Int?) -> WeatherCondition {
        switch code {
        case 0: return WeatherCondition(title: "Clear sky", icon: "sun.max.fill")
        case 1, 2: return WeatherCondition(title: "Partly cloudy", icon: "cloud.sun.fill")
        case 3: return WeatherCondition(title: "Overcast", icon: "cloud.fill")
        case 45, 48: return WeatherCondition(title: "Fog", icon: "cloud.fog.fill")
        case 51, 53, 55, 56, 57: return WeatherCondition(title: "Drizzle", icon: "cloud.drizzle.fill")
        case 61, 63, 65, 66, 67, 80, 81, 82: return WeatherCondition(title: "Rain", icon: "cloud.rain.fill")
        case 71, 73, 75, 77, 85, 86: return WeatherCondition(title: "Snow", icon: "cloud.snow.fill")
        case 95, 96, 99: return WeatherCondition(title: "Thunderstorm", icon: "cloud.bolt.rain.fill")
        default: return WeatherCondition(title: "Unknown conditions", icon: "questionmark.circle")
        }
    }
}
