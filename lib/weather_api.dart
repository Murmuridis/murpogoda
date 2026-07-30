import 'dart:convert';
import 'package:http/http.dart' as http;

/// City with coordinates.
class City {
  final String name;
  final String country;
  final double lat;
  final double lon;

  City({
    required this.name,
    required this.country,
    required this.lat,
    required this.lon,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'country': country,
        'lat': lat,
        'lon': lon,
      };

  factory City.fromJson(Map<String, dynamic> j) => City(
        name: j['name'] as String,
        country: j['country'] as String? ?? '',
        lat: (j['lat'] as num).toDouble(),
        lon: (j['lon'] as num).toDouble(),
      );

  String get id => '$lat,$lon';
}

/// Current + daily forecast for a city.
class Weather {
  final double currentTemp;
  final double feelsLike;
  final int weatherCode;
  final double windSpeed;
  final List<DailyForecast> daily;

  Weather({
    required this.currentTemp,
    required this.feelsLike,
    required this.weatherCode,
    required this.windSpeed,
    required this.daily,
  });
}

class DailyForecast {
  final DateTime date;
  final double tempMax;
  final double tempMin;
  final int weatherCode;

  DailyForecast({
    required this.date,
    required this.tempMax,
    required this.tempMin,
    required this.weatherCode,
  });
}

class WeatherApi {
  /// Search for cities by name using Open-Meteo's free geocoding API.
  static Future<List<City>> searchCity(String query) async {
    if (query.trim().isEmpty) return [];
    final url = Uri.parse(
      'https://geocoding-api.open-meteo.com/v1/search'
      '?name=${Uri.encodeComponent(query)}&count=10&language=ru&format=json',
    );
    final res = await http.get(url);
    if (res.statusCode != 200) {
      throw Exception('Ошибка поиска (${res.statusCode})');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final results = data['results'] as List<dynamic>?;
    if (results == null) return [];
    return results.map((r) {
      final m = r as Map<String, dynamic>;
      return City(
        name: m['name'] as String,
        country: m['country'] as String? ?? '',
        lat: (m['latitude'] as num).toDouble(),
        lon: (m['longitude'] as num).toDouble(),
      );
    }).toList();
  }

  /// Fetch current weather + 7-day forecast for a city.
  static Future<Weather> fetchWeather(City city) async {
    final url = Uri.parse(
      'https://api.open-meteo.com/v1/forecast'
      '?latitude=${city.lat}&longitude=${city.lon}'
      '&current=temperature_2m,apparent_temperature,weather_code,wind_speed_10m'
      '&daily=weather_code,temperature_2m_max,temperature_2m_min'
      '&timezone=auto&forecast_days=7',
    );
    final res = await http.get(url);
    if (res.statusCode != 200) {
      throw Exception('Ошибка загрузки (${res.statusCode})');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final current = data['current'] as Map<String, dynamic>;
    final daily = data['daily'] as Map<String, dynamic>;

    final times = (daily['time'] as List).cast<String>();
    final maxes = (daily['temperature_2m_max'] as List).cast<num>();
    final mins = (daily['temperature_2m_min'] as List).cast<num>();
    final codes = (daily['weather_code'] as List).cast<num>();

    final forecast = <DailyForecast>[];
    for (var i = 0; i < times.length; i++) {
      forecast.add(DailyForecast(
        date: DateTime.parse(times[i]),
        tempMax: maxes[i].toDouble(),
        tempMin: mins[i].toDouble(),
        weatherCode: codes[i].toInt(),
      ));
    }

    return Weather(
      currentTemp: (current['temperature_2m'] as num).toDouble(),
      feelsLike: (current['apparent_temperature'] as num).toDouble(),
      weatherCode: (current['weather_code'] as num).toInt(),
      windSpeed: (current['wind_speed_10m'] as num).toDouble(),
      daily: forecast,
    );
  }
}

/// Map WMO weather codes to an emoji + Russian description.
class WeatherInfo {
  final String emoji;
  final String description;
  const WeatherInfo(this.emoji, this.description);

  static WeatherInfo fromCode(int code) {
    switch (code) {
      case 0:
        return const WeatherInfo('☀️', 'Ясно');
      case 1:
        return const WeatherInfo('🌤️', 'Преимущественно ясно');
      case 2:
        return const WeatherInfo('⛅', 'Переменная облачность');
      case 3:
        return const WeatherInfo('☁️', 'Пасмурно');
      case 45:
      case 48:
        return const WeatherInfo('🌫️', 'Туман');
      case 51:
      case 53:
      case 55:
        return const WeatherInfo('🌦️', 'Морось');
      case 56:
      case 57:
        return const WeatherInfo('🌧️', 'Ледяная морось');
      case 61:
      case 63:
      case 65:
        return const WeatherInfo('🌧️', 'Дождь');
      case 66:
      case 67:
        return const WeatherInfo('🌧️', 'Ледяной дождь');
      case 71:
      case 73:
      case 75:
        return const WeatherInfo('🌨️', 'Снег');
      case 77:
        return const WeatherInfo('🌨️', 'Снежная крупа');
      case 80:
      case 81:
      case 82:
        return const WeatherInfo('🌦️', 'Ливень');
      case 85:
      case 86:
        return const WeatherInfo('🌨️', 'Снегопад');
      case 95:
        return const WeatherInfo('⛈️', 'Гроза');
      case 96:
      case 99:
        return const WeatherInfo('⛈️', 'Гроза с градом');
      default:
        return const WeatherInfo('🌡️', 'Неизвестно');
    }
  }
}
