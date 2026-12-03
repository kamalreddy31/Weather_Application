# Weather App

A Flutter weather app that displays current conditions, an hourly forecast, and a 7-day forecast for a selected city.

## Features

- Search worldwide for a city, see geocoding suggestions, and choose a location.
- Use the device's current location to load local weather and detect the city.
- View temperature, feels-like temperature, humidity, wind speed, UV index, and conditions.
- Browse weather for the previous 12 hours, the current hour, and the next 12 hours.
- View daily weather conditions and minimum/maximum temperatures for the next seven days.
- See animated weather illustrations for sunny, cloudy, rainy, foggy, windy, snowy, and nighttime conditions.
- Retry after network or API errors.

## Data source

Weather forecasts and city coordinates are provided by the [Open-Meteo Forecast API](https://open-meteo.com/en/docs) and [Geocoding API](https://open-meteo.com/en/docs/geocoding-api). An internet connection is required. No API key is configured by this app.

On Android, current-location access requests foreground coarse/fine location permission only after the user taps the location button. On iOS, the app requests when-in-use authorization. City names are resolved with the native platform geocoder. If location permission was permanently denied, the app offers a shortcut to app settings. Device-city detection is currently unavailable on web; city search remains available there.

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

- `lib/main.dart` — application entry point and app configuration.
- `lib/models/weather_model.dart` — validated weather and city models parsed from JSON.
- `lib/services/weather_service.dart` — Open-Meteo weather and geocoding requests.
- `lib/services/location_service.dart` — device permission, location, and reverse-geocoding flow.
- `lib/screens/weather_screen.dart` — weather screen state and page layout.
- `lib/widgets/` — reusable city search, weather metric cards, hourly and daily forecast, and weather animation widgets.
- `lib/utils/weather_code_utils.dart` — shared weather-code labels and icons.
- `test/widget_test.dart` — widget tests using mocked API responses.
- `test/models/`, `test/services/`, and `test/utils/` — model parsing, API request, and weather-code tests.
