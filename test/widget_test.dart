// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weather_app/main.dart';

void main() {
  testWidgets('shows weather data after a successful API response', (
    tester,
  ) async {
    final client = MockClient((request) async {
      expect(
        request.url.queryParameters['current']!.split(','),
        isNot(contains('time')),
      );
      return Response(weatherResponse(), 200);
    });

    await tester.pumpWidget(WeatherApp(client: client));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Weather App'), findsOneWidget);
    expect(find.byKey(const Key('city-name')), findsOneWidget);
    expect(find.text('30.0°C'), findsOneWidget);
    expect(find.text('Clear Sky'), findsOneWidget);
    expect(find.byKey(const Key('weather-animation-sunny')), findsOneWidget);
    expect(find.byKey(const Key('hourly-weather--12')), findsOneWidget);
    expect(find.text('12h ago'), findsOneWidget);
    expect(
      find.text('Hourly weather · 12 hours before and after'),
      findsOneWidget,
    );
    final forecastList = find.byKey(const Key('hourly-forecast-list'));
    await tester.ensureVisible(forecastList);
    await tester.drag(forecastList, const Offset(-5000, 0));
    await tester.pump();
    expect(find.text('+12h'), findsOneWidget);
  });

  testWidgets('shows day and night animations for weather conditions', (
    tester,
  ) async {
    final samples = <({int code, double wind, bool isDay, String animation})>[
      (code: 0, wind: 10, isDay: true, animation: 'sunny'),
      (code: 0, wind: 10, isDay: false, animation: 'moon'),
      (code: 1, wind: 10, isDay: true, animation: 'cloudyDay'),
      (code: 1, wind: 10, isDay: false, animation: 'cloudyNight'),
      (code: 61, wind: 10, isDay: true, animation: 'rainDay'),
      (code: 61, wind: 10, isDay: false, animation: 'rainNight'),
      (code: 45, wind: 10, isDay: true, animation: 'fog'),
      (code: 85, wind: 10, isDay: true, animation: 'snow'),
      (code: 0, wind: 35, isDay: true, animation: 'wind'),
      (code: 1200, wind: 10, isDay: true, animation: 'unknown'),
    ];
    var requestIndex = 0;
    final client = MockClient((request) async {
      final sample = samples[requestIndex++ % samples.length];
      return Response(
        weatherResponse(
          temperature: 20,
          weatherCode: sample.code,
          windSpeed: sample.wind,
          isDay: sample.isDay,
        ),
        200,
      );
    });

    await tester.pumpWidget(WeatherApp(client: client));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    for (final sample in samples) {
      expect(
        find.byKey(Key('weather-animation-${sample.animation}')),
        findsOneWidget,
      );
      if (sample != samples.last) {
        await tester.ensureVisible(find.text('Refresh Weather'));
        await tester.tap(find.text('Refresh Weather'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
  });

  testWidgets('loads weather for a searched city', (tester) async {
    var weatherRequests = 0;
    final client = MockClient((request) async {
      if (request.url.host == 'geocoding-api.open-meteo.com') {
        return Response('''
          {
            "results": [
              {
                "name": "Pune",
                "latitude": 18.52,
                "longitude": 73.85,
                "country": "India"
              }
            ]
          }
          ''', 200);
      }

      weatherRequests++;
      return Response(
        weatherResponse(
          temperature: weatherRequests == 1 ? 30 : 27,
          feelsLike: 29,
          humidity: 55,
          weatherCode: 1,
          windSpeed: 8,
        ),
        200,
      );
    });

    await tester.pumpWidget(WeatherApp(client: client));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byKey(const Key('city-search-field')), 'Pune');
    await tester.tap(find.byKey(const Key('city-search-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();

    expect(find.text('Pune, India'), findsOneWidget);
    expect(find.text('27.0°C'), findsOneWidget);
    expect(weatherRequests, 2);
  });

  testWidgets('can correct a city search after no results', (tester) async {
    var searches = 0;
    final client = MockClient((request) async {
      if (request.url.host == 'geocoding-api.open-meteo.com') {
        searches++;
        if (searches == 1) {
          return Response('{"results":[]}', 200);
        }
        return Response('''
          {
            "results": [
              {
                "name": "Pune",
                "latitude": 18.52,
                "longitude": 73.85,
                "country": "India"
              }
            ]
          }
          ''', 200);
      }
      return Response(weatherResponse(), 200);
    });

    await tester.pumpWidget(WeatherApp(client: client));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(
      find.byKey(const Key('city-search-field')),
      'NoSuchCity',
    );
    await tester.tap(find.byKey(const Key('city-search-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('No cities found for "NoSuchCity".'), findsOneWidget);
    expect(find.byKey(const Key('city-search-field')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('city-search-field')), 'Pune');
    await tester.tap(find.byKey(const Key('city-search-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();

    expect(find.text('Pune, India'), findsOneWidget);
    expect(searches, 2);
  });

  testWidgets('lets the user select between matching cities', (tester) async {
    final client = MockClient((request) async {
      if (request.url.host == 'geocoding-api.open-meteo.com') {
        expect(request.url.queryParameters['count'], '5');
        return Response('''
          {
            "results": [
              {
                "name": "Springfield",
                "admin1": "Illinois",
                "country": "United States",
                "latitude": 39.78,
                "longitude": -89.64
              },
              {
                "name": "Springfield",
                "admin1": "Massachusetts",
                "country": "United States",
                "latitude": 42.10,
                "longitude": -72.59
              }
            ]
          }
          ''', 200);
      }
      return Response(weatherResponse(), 200);
    });

    await tester.pumpWidget(WeatherApp(client: client));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(
      find.byKey(const Key('city-search-field')),
      'Springfield',
    );
    await tester.tap(find.byKey(const Key('city-search-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Choose a city'), findsOneWidget);
    await tester.tap(find.text('Springfield, Illinois, United States'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Springfield, Illinois, United States'), findsOneWidget);
  });

  testWidgets('shows an HTTP error and retries the weather request', (
    tester,
  ) async {
    var attempts = 0;
    final client = MockClient((request) async {
      attempts++;
      return attempts == 1
          ? Response('', 503)
          : Response(weatherResponse(), 200);
    });

    await tester.pumpWidget(WeatherApp(client: client));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Weather service returned HTTP 503.'), findsOneWidget);
    expect(find.byKey(const Key('city-search-field')), findsOneWidget);

    await tester.tap(find.text('Try Again'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('30.0°C'), findsOneWidget);
    expect(attempts, 2);
  });
}

String weatherResponse({
  double temperature = 30,
  double feelsLike = 33,
  int humidity = 60,
  int weatherCode = 0,
  double windSpeed = 12,
  bool isDay = true,
}) {
  final currentTime = DateTime(2026, 12, 3, isDay ? 12 : 0);
  final baseTime = currentTime.subtract(const Duration(hours: 12));
  final times = List.generate(
    25,
    (index) => baseTime.add(Duration(hours: index)).toIso8601String(),
  );
  return jsonEncode({
    'current': {
      'time': times[12],
      'is_day': isDay ? 1 : 0,
      'temperature_2m': temperature,
      'apparent_temperature': feelsLike,
      'relative_humidity_2m': humidity,
      'weather_code': weatherCode,
      'wind_speed_10m': windSpeed,
    },
    'hourly': {
      'time': times,
      'temperature_2m': List.filled(times.length, temperature),
      'weather_code': List.filled(times.length, weatherCode),
      'is_day': List.generate(times.length, (index) {
        final hour = DateTime.parse(times[index]).hour;
        return hour >= 6 && hour < 18 ? 1 : 0;
      }),
    },
  });
}
