import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:weather_app/services/weather_service.dart';

void main() {
  test('requests and parses current, hourly, and seven-day weather', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/v1/forecast');
      expect(request.url.queryParameters['latitude'], '51.5');
      expect(request.url.queryParameters['longitude'], '-0.12');
      expect(
        request.url.queryParameters['current']!.split(','),
        isNot(contains('time')),
      );
      expect(
        request.url.queryParameters['current']!.split(','),
        contains('uv_index'),
      );
      expect(request.url.queryParameters['past_days'], '1');
      expect(request.url.queryParameters['forecast_days'], '7');
      expect(
        request.url.queryParameters['daily'],
        'weather_code,temperature_2m_min,temperature_2m_max',
      );
      return Response(jsonEncode(_weatherResponse()), 200);
    });

    final weather = await WeatherService(client)
        .fetchWeather(latitude: 51.5, longitude: -0.12);

    expect(weather.temperature, 20);
    expect(weather.hourlyForecast, hasLength(25));
    expect(weather.dailyForecast, hasLength(7));
    expect(weather.dailyForecast.first.date, DateTime(2026, 12, 3));
    expect(weather.dailyForecast.first.minTemperature, 10);
    expect(weather.dailyForecast.first.maxTemperature, 20);
  });
}

Map<String, dynamic> _weatherResponse() {
  final currentTime = DateTime(2026, 12, 3, 12);
  final hourlyTimes = List.generate(
    25,
    (index) => currentTime
        .subtract(const Duration(hours: 12))
        .add(Duration(hours: index))
        .toIso8601String(),
  );
  final dailyDates = List.generate(
    8,
    (index) => currentTime
        .add(Duration(days: index - 1))
        .toIso8601String()
        .substring(0, 10),
  );
  return {
    'current': {
      'time': currentTime.toIso8601String(),
      'temperature_2m': 20,
      'apparent_temperature': 19,
      'relative_humidity_2m': 55,
      'weather_code': 1,
      'wind_speed_10m': 8,
      'uv_index': 5.3,
      'is_day': 1,
    },
    'hourly': {
      'time': hourlyTimes,
      'temperature_2m': List<double>.filled(25, 20),
      'weather_code': List<int>.filled(25, 1),
      'is_day': List<int>.filled(25, 1),
    },
    'daily': {
      'time': dailyDates,
      'temperature_2m_min': List<double>.filled(8, 10),
      'temperature_2m_max': List<double>.filled(8, 20),
      'weather_code': List<int>.filled(8, 1),
    },
  };
}
