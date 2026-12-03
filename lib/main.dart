import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'services/location_service.dart';
import 'screens/weather_screen.dart';

void main() {
  runApp(const WeatherApp());
}

class WeatherApp extends StatelessWidget {
  final http.Client? client;
  final CurrentLocationProvider? locationProvider;

  const WeatherApp({super.key, this.client, this.locationProvider});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Weather App',
      theme: ThemeData.dark(),
      home: WeatherScreen(
        client: client,
        locationProvider: locationProvider,
      ),
    );
  }
}
