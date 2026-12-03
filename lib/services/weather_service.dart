import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/weather_model.dart';

class WeatherApiException implements Exception {
  final String message;

  const WeatherApiException(this.message);

  @override
  String toString() => message;
}

class WeatherService {
  final http.Client _client;

  const WeatherService(this._client);

  Future<WeatherModel> fetchWeather({
    required double latitude,
    required double longitude,
  }) async {
    final url = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current': 'temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m,is_day,uv_index',
      'hourly': 'temperature_2m,weather_code,is_day',
      'daily': 'weather_code,temperature_2m_min,temperature_2m_max',
      'past_days': '1',
      'forecast_days': '7',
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
    return WeatherModel.fromJson(data);
  }

  Future<List<CityLocationModel>> searchCities(String query) async {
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
    if (rawResults == null) return [];
    if (rawResults is! List) {
      throw const FormatException('City search returned invalid results.');
    }
    if (rawResults.isEmpty) return [];

    return rawResults.map((rawLocation) {
      if (rawLocation is! Map<String, dynamic>) {
        throw const FormatException('City search returned invalid results.');
      }
      return CityLocationModel.fromJson(rawLocation);
    }).toList();
  }

  Map<String, dynamic> _decodeObject(String body, String label) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw FormatException('$label is invalid.');
    }
    return decoded;
  }
}
