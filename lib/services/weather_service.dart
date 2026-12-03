import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

class WeatherApiException implements Exception {
  final String message;

  const WeatherApiException(this.message);

  @override
  String toString() => message;
}

class HourlyWeather {
  final DateTime time;
  final double temperature;
  final int weatherCode;
  final bool isDay;
  final int offsetHours;

  const HourlyWeather({
    required this.time,
    required this.temperature,
    required this.weatherCode,
    required this.isDay,
    required this.offsetHours,
  });
}

class WeatherData {
  final double temperature;
  final double feelsLike;
  final int humidity;
  final double windSpeed;
  final int weatherCode;
  final bool isDay;
  final List<HourlyWeather> hourlyForecast;

  const WeatherData({
    required this.temperature,
    required this.feelsLike,
    required this.humidity,
    required this.windSpeed,
    required this.weatherCode,
    required this.isDay,
    required this.hourlyForecast,
  });
}

class CityLocation {
  final String name;
  final String? region;
  final String? country;
  final double latitude;
  final double longitude;

  const CityLocation({
    required this.name,
    required this.region,
    required this.country,
    required this.latitude,
    required this.longitude,
  });

  String get displayName => [
    name,
    if (region != null && region!.isNotEmpty) region!,
    if (country != null && country!.isNotEmpty) country!,
  ].join(', ');
}

class WeatherService {
  final http.Client _client;

  const WeatherService(this._client);

  Future<WeatherData> fetchWeather({
    required double latitude,
    required double longitude,
  }) async {
    final url = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current': 'temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m,is_day',
      'hourly': 'temperature_2m,weather_code,is_day',
      'past_days': '1',
      'forecast_days': '2',
      'timezone': 'auto',
    });
    final response = await _client
        .get(url)
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw WeatherApiException(
        'Weather service returned HTTP ${response.statusCode}.',
      );
    }

    final data = _decodeObject(response.body, 'Weather response');
    final current = data['current'];
    if (current is! Map<String, dynamic>) {
      throw const FormatException('Weather response is missing current data.');
    }

    final currentTime = DateTime.parse(_requiredString(current, 'time'));
    final hourlyForecast = _parseHourlyForecast(data['hourly'], currentTime);
    return WeatherData(
      temperature: _requiredNumber(current, 'temperature_2m').toDouble(),
      feelsLike: _requiredNumber(current, 'apparent_temperature').toDouble(),
      humidity: _requiredNumber(current, 'relative_humidity_2m').toInt(),
      windSpeed: _requiredNumber(current, 'wind_speed_10m').toDouble(),
      weatherCode: _requiredNumber(current, 'weather_code').toInt(),
      isDay: _requiredNumber(current, 'is_day').toInt() == 1,
      hourlyForecast: hourlyForecast,
    );
  }

  Future<List<CityLocation>> searchCities(String query) async {
    final url = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': query,
      'count': '5',
      'language': 'en',
      'format': 'json',
    });
    final response = await _client
        .get(url)
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw WeatherApiException(
        'City search returned HTTP ${response.statusCode}.',
      );
    }

    final data = _decodeObject(response.body, 'City search response');
    final rawResults = data['results'];
    if (rawResults is! List || rawResults.isEmpty) {
      throw WeatherApiException('No cities found for "$query".');
    }

    return rawResults.map((rawLocation) {
      if (rawLocation is! Map<String, dynamic>) {
        throw const FormatException('City search returned invalid results.');
      }
      return CityLocation(
        name: _requiredString(rawLocation, 'name'),
        region: rawLocation['admin1'] as String?,
        country: rawLocation['country'] as String?,
        latitude: _requiredNumber(rawLocation, 'latitude').toDouble(),
        longitude: _requiredNumber(rawLocation, 'longitude').toDouble(),
      );
    }).toList();
  }

  List<HourlyWeather> _parseHourlyForecast(
    dynamic hourlyData,
    DateTime currentTime,
  ) {
    if (hourlyData is! Map<String, dynamic>) {
      throw const FormatException('Hourly forecast data is missing.');
    }

    final times = hourlyData['time'];
    final temperatures = hourlyData['temperature_2m'];
    final weatherCodes = hourlyData['weather_code'];
    final dayFlags = hourlyData['is_day'];
    if (times is! List ||
        temperatures is! List ||
        weatherCodes is! List ||
        dayFlags is! List ||
        times.isEmpty ||
        times.length != temperatures.length ||
        times.length != weatherCodes.length ||
        times.length != dayFlags.length) {
      throw const FormatException('Hourly forecast data is incomplete.');
    }

    var currentIndex = 0;
    var smallestDifference = DateTime.parse(times.first as String)
        .difference(currentTime)
        .inSeconds
        .abs();
    for (var index = 1; index < times.length; index++) {
      final time = DateTime.parse(times[index] as String);
      final difference = time.difference(currentTime).inSeconds.abs();
      if (difference < smallestDifference) {
        smallestDifference = difference;
        currentIndex = index;
      }
    }

    final startIndex = currentIndex > 12 ? currentIndex - 12 : 0;
    final endIndex = math.min(currentIndex + 13, times.length);
    return List.generate(endIndex - startIndex, (index) {
      final hourlyIndex = startIndex + index;
      return HourlyWeather(
        time: DateTime.parse(times[hourlyIndex] as String),
        temperature: (temperatures[hourlyIndex] as num).toDouble(),
        weatherCode: (weatherCodes[hourlyIndex] as num).toInt(),
        isDay: (dayFlags[hourlyIndex] as num).toInt() == 1,
        offsetHours: hourlyIndex - currentIndex,
      );
    });
  }

  Map<String, dynamic> _decodeObject(String body, String label) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw FormatException('$label is invalid.');
    }
    return decoded;
  }

  String _requiredString(Map<String, dynamic> values, String key) {
    final value = values[key];
    if (value is! String || value.isEmpty) {
      throw FormatException('Response is missing "$key".');
    }
    return value;
  }

  num _requiredNumber(Map<String, dynamic> values, String key) {
    final value = values[key];
    if (value is! num) {
      throw FormatException('Response is missing "$key".');
    }
    return value;
  }
}
