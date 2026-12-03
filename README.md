# Weather App

A Flutter weather app that displays current conditions and an hourly forecast for a selected city.

## Features

- Search for a city and choose from matching locations.
- View temperature, feels-like temperature, humidity, wind speed, and conditions.
- Browse weather for the previous 12 hours, the current hour, and the next 12 hours.
- See animated weather illustrations for sunny, cloudy, rainy, foggy, windy, snowy, and nighttime conditions.
- Retry after network or API errors.

## Data source

Weather forecasts and city coordinates are provided by the [Open-Meteo Forecast API](https://open-meteo.com/en/docs) and [Geocoding API](https://open-meteo.com/en/docs/geocoding-api). An internet connection is required. No API key is configured by this app.

## Requirements

- Flutter SDK with Dart SDK `^3.14.0` (see `pubspec.yaml`).
- A browser, emulator, or connected device supported by Flutter.

## Run the app

From the project directory:

```shell
flutter pub get
flutter run
```

To run in Chrome:

```shell
flutter run -d chrome
```

To choose another device, list available devices with `flutter devices`, then use `flutter run -d <device-id>`.

## Checks

Run the widget tests and static analysis with:

```shell
flutter test
flutter analyze
```

## Project layout

- `lib/main.dart` — app setup, weather screen, and UI state.
- `lib/services/weather_service.dart` — Open-Meteo requests and response parsing.
- `lib/widgets/weather_animation.dart` — animated weather illustrations.
- `test/widget_test.dart` — widget tests using mocked API responses.
