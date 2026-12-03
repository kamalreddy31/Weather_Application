import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/models/weather_model.dart';

void main() {
  test('parses current weather and a centered 25-hour forecast', () {
    final model = WeatherModel.fromJson(_weatherJson());

    expect(model.temperature, 24.5);
    expect(model.feelsLike, 25.0);
    expect(model.humidity, 60);
    expect(model.windSpeed, 8.5);
    expect(model.uvIndex, 4.2);
    expect(model.weatherCode, 1);
    expect(model.isDay, isTrue);
    expect(model.hourlyForecast, hasLength(25));
    expect(model.hourlyForecast.first.offsetHours, -12);
    expect(model.hourlyForecast[12].offsetHours, 0);
    expect(model.hourlyForecast.last.offsetHours, 12);
    expect(model.dailyForecast, hasLength(7));
    expect(model.dailyForecast.first.date, DateTime(2026, 12, 3));
    expect(model.dailyForecast.last.date, DateTime(2026, 12, 9));
  });

  test('rejects incomplete hourly forecast data', () {
    final json = _weatherJson();
    (json['hourly'] as Map<String, dynamic>)['weather_code'] = [0];

    expect(() => WeatherModel.fromJson(json), throwsFormatException);
  });

  test('rejects daily data with fewer than seven forecast dates', () {
    final json = _weatherJson();
    (json['daily'] as Map<String, dynamic>)['time'] = ['2026-12-03'];

    expect(() => WeatherModel.fromJson(json), throwsFormatException);
  });

  test('formats city names with available region and country', () {
    final city = CityLocationModel.fromJson({
      'name': 'Springfield',
      'admin1': 'Illinois',
      'country': 'United States',
      'latitude': 39.78,
      'longitude': -89.64,
    });

    expect(city.displayName, 'Springfield, Illinois, United States');
  });
}

Map<String, dynamic> _weatherJson() {
  final currentTime = DateTime(2026, 12, 3, 12);
  final times = List.generate(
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
      'temperature_2m': 24.5,
      'apparent_temperature': 25.0,
      'relative_humidity_2m': 60,
      'weather_code': 1,
      'wind_speed_10m': 8.5,
      'uv_index': 4.2,
      'is_day': 1,
    },
    'hourly': {
      'time': times,
      'temperature_2m': List<double>.filled(25, 24.5),
      'weather_code': List<int>.filled(25, 1),
      'is_day': List<int>.filled(25, 1),
    },
    'daily': {
      'time': dailyDates,
      'temperature_2m_min': List<double>.filled(8, 15),
      'temperature_2m_max': List<double>.filled(8, 25),
      'weather_code': List<int>.filled(8, 0),
    },
  };
}
