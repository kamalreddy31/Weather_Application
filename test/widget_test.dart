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
import 'package:weather_app/models/weather_model.dart';
import 'package:weather_app/services/location_service.dart';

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

    expect(find.byKey(const Key('city-name')), findsOneWidget);
    expect(find.text('30.0°C'), findsOneWidget);
    expect(find.byKey(const Key('weather-metric-uv')), findsOneWidget);
    expect(find.text('7.2'), findsOneWidget);
    expect(find.byKey(const Key('current-weather-condition')), findsOneWidget);
    expect(find.byKey(const Key('weather-animation-sunny')), findsOneWidget);
    expect(find.byKey(const Key('hourly-weather--12')), findsOneWidget);
    expect(find.text('12h ago'), findsOneWidget);
    expect(find.text('Hourly forecast'), findsOneWidget);
    expect(find.text('Past 12 hours · Next 12 hours'), findsOneWidget);
    expect(find.text('7-day forecast'), findsOneWidget);
    expect(find.byKey(const Key('daily-weather-0')), findsOneWidget);
    expect(find.byKey(const Key('daily-weather-6')), findsOneWidget);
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
      (code: 1, wind: 10, isDay: true, animation: 'sunny'),
      (code: 1, wind: 10, isDay: false, animation: 'moon'),
      (code: 2, wind: 10, isDay: true, animation: 'cloudyDay'),
      (code: 2, wind: 10, isDay: false, animation: 'cloudyNight'),
      (code: 3, wind: 10, isDay: true, animation: 'cloudyDay'),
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
        findsAtLeastNWidgets(1),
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

  testWidgets('shows city suggestions and fetches weather for the selection', (
    tester,
  ) async {
    final weatherCoordinates = <(String?, String?)>[];
    final client = MockClient((request) async {
      if (request.url.host == 'geocoding-api.open-meteo.com') {
        expect(request.url.queryParameters['name'], 'London');
        return Response('''
          {
            "results": [
              {
                "name": "London",
                "admin1": "England",
                "country": "United Kingdom",
                "latitude": 51.5,
                "longitude": -0.12
              }
            ]
          }
          ''', 200);
      }

      weatherCoordinates.add((
        request.url.queryParameters['latitude'],
        request.url.queryParameters['longitude'],
      ));
      return Response(weatherResponse(), 200);
    });

    await tester.pumpWidget(WeatherApp(client: client));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(
      find.byKey(const Key('city-search-field')),
      'London',
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const Key('city-suggestion-panel')),
        matching: find.text('London'),
      ),
      findsOneWidget,
    );
    expect(find.text('England, United Kingdom'), findsOneWidget);

    await tester.tap(find.byKey(const Key('city-suggestion-51.5--0.12')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();

    expect(find.text('London, England, United Kingdom'), findsOneWidget);
    expect(weatherCoordinates, hasLength(2));
    expect(weatherCoordinates.last, ('51.5', '-0.12'));
  });

  testWidgets('supports two-letter searches without repeating geocoding', (
    tester,
  ) async {
    var geocodingRequests = 0;
    final weatherCoordinates = <(String?, String?)>[];
    final client = MockClient((request) async {
      if (request.url.host == 'geocoding-api.open-meteo.com') {
        geocodingRequests++;
        expect(request.url.queryParameters['name'], 'LA');
        return Response('''
          {
            "results": [
              {
                "name": "LA",
                "country": "United States",
                "latitude": 34.05,
                "longitude": -118.24
              }
            ]
          }
          ''', 200);
      }

      weatherCoordinates.add((
        request.url.queryParameters['latitude'],
        request.url.queryParameters['longitude'],
      ));
      return Response(weatherResponse(), 200);
    });

    await tester.pumpWidget(WeatherApp(client: client));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byKey(const Key('city-search-field')), 'LA');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const Key('city-suggestion-panel')),
        matching: find.text('LA'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('city-search-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();

    expect(find.text('LA, United States'), findsOneWidget);
    expect(geocodingRequests, 1);
    expect(weatherCoordinates.last, ('34.05', '-118.24'));
  });

  testWidgets('shows feedback when a city has no suggestions', (tester) async {
    final client = MockClient((request) async {
      if (request.url.host == 'geocoding-api.open-meteo.com') {
        return Response('{"results":[]}', 200);
      }
      return Response(weatherResponse(), 200);
    });

    await tester.pumpWidget(WeatherApp(client: client));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(
      find.byKey(const Key('city-search-field')),
      'Atlantis',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(find.text('No cities found for "Atlantis".'), findsOneWidget);
  });

  testWidgets('loads weather and city name from the current location', (
    tester,
  ) async {
    final locationProvider = _FakeCurrentLocationProvider(
      location: const CityLocationModel(
        name: 'Pune',
        region: 'Maharashtra',
        country: 'India',
        latitude: 18.52,
        longitude: 73.85,
      ),
    );
    final weatherCoordinates = <(String?, String?)>[];
    final client = MockClient((request) async {
      weatherCoordinates.add((
        request.url.queryParameters['latitude'],
        request.url.queryParameters['longitude'],
      ));
      return Response(weatherResponse(), 200);
    });

    await tester.pumpWidget(
      WeatherApp(client: client, locationProvider: locationProvider),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('current-location-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();

    expect(find.text('Pune, Maharashtra, India'), findsOneWidget);
    expect(weatherCoordinates, hasLength(2));
    expect(weatherCoordinates.last, ('18.52', '73.85'));
  });

  testWidgets('shows denied location permission feedback', (tester) async {
    final locationProvider = _FakeCurrentLocationProvider(
      location: const CityLocationModel(
        name: 'Pune',
        region: null,
        country: 'India',
        latitude: 18.52,
        longitude: 73.85,
      ),
      failure: const LocationServiceException(LocationFailure.permissionDenied),
    );
    final client = MockClient((_) async => Response(weatherResponse(), 200));

    await tester.pumpWidget(
      WeatherApp(client: client, locationProvider: locationProvider),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('current-location-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.text(
        'Location permission was denied. Allow access to use your current location.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('offers app settings when location permission is permanent', (
    tester,
  ) async {
    final locationProvider = _FakeCurrentLocationProvider(
      location: const CityLocationModel(
        name: 'Pune',
        region: null,
        country: 'India',
        latitude: 18.52,
        longitude: 73.85,
      ),
      failure: const LocationServiceException(
        LocationFailure.permissionPermanentlyDenied,
      ),
    );
    final client = MockClient((_) async => Response(weatherResponse(), 200));

    await tester.pumpWidget(
      WeatherApp(client: client, locationProvider: locationProvider),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('current-location-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Location access needed'), findsOneWidget);
    await tester.tap(find.text('Open app settings'));
    await tester.pump();
    await tester.pump();
    expect(locationProvider.appSettingsOpened, isTrue);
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

  testWidgets('shows a helpful message when the network is unavailable', (
    tester,
  ) async {
    final client = MockClient(
      (_) async => throw ClientException('network unavailable'),
    );

    await tester.pumpWidget(WeatherApp(client: client));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.text(
        'Could not connect to the weather service. Check your connection.',
      ),
      findsOneWidget,
    );
    expect(find.text('Try Again'), findsOneWidget);
  });
}

class _FakeCurrentLocationProvider implements CurrentLocationProvider {
  final CityLocationModel location;
  final Object? failure;
  bool appSettingsOpened = false;

  _FakeCurrentLocationProvider({required this.location, this.failure});

  @override
  Future<CityLocationModel> getCurrentCity() async {
    if (failure != null) throw failure!;
    return location;
  }

  @override
  Future<bool> openAppSettings() async {
    appSettingsOpened = true;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async => true;
}

String weatherResponse({
  double temperature = 30,
  double feelsLike = 33,
  int humidity = 60,
  int weatherCode = 0,
  double windSpeed = 12,
  double uvIndex = 7.2,
  bool isDay = true,
}) {
  final currentTime = DateTime(2026, 12, 3, isDay ? 12 : 0);
  final baseTime = currentTime.subtract(const Duration(hours: 12));
  final times = List.generate(
    25,
    (index) => baseTime.add(Duration(hours: index)).toIso8601String(),
  );
  final dailyDates = List.generate(
    8,
    (index) => currentTime
        .add(Duration(days: index - 1))
        .toIso8601String()
        .substring(0, 10),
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
      'uv_index': uvIndex,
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
    'daily': {
      'time': dailyDates,
      'temperature_2m_min': List<double>.filled(8, 15),
      'temperature_2m_max': List<double>.filled(8, 25),
      'weather_code': List<int>.filled(8, 0),
    },
  });
}
