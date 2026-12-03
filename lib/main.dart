import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'services/weather_service.dart';
import 'widgets/weather_animation.dart';

void main() {
  runApp(const WeatherApp());
}

class WeatherApp extends StatelessWidget {
  final http.Client? client;

  const WeatherApp({super.key, this.client});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Weather App',
      theme: ThemeData.dark(),
      home: WeatherScreen(client: client),
    );
  }
}

class WeatherScreen extends StatefulWidget {
  final http.Client? client;

  const WeatherScreen({super.key, this.client});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  late final http.Client _client;
  late final bool _ownsClient;
  late final WeatherService _weatherService;
  final TextEditingController _cityController = TextEditingController(
    text: 'Hyderabad',
  );

  double temperature = 0;
  double feelsLike = 0;
  int humidity = 0;
  double windSpeed = 0;
  double latitude = 17.3850;
  double longitude = 78.4867;
  bool isDay = true;
  List<HourlyWeather> hourlyForecast = [];

  String cityName = 'Hyderabad';
  String weatherCondition = "Loading...";
  bool isLoading = true;
  String? errorMessage;
  bool _retryCitySearch = false;

  @override
  void initState() {
    super.initState();
    _ownsClient = widget.client == null;
    _client = widget.client ?? http.Client();
    _weatherService = WeatherService(_client);
    fetchWeather();
  }

  @override
  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
    _cityController.dispose();
    super.dispose();
  }

  Future<void> fetchWeather() async {
    _retryCitySearch = false;
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final weather = await _weatherService.fetchWeather(
        latitude: latitude,
        longitude: longitude,
      );
      if (!mounted) return;
      setState(() {
        temperature = weather.temperature;
        feelsLike = weather.feelsLike;
        humidity = weather.humidity;
        windSpeed = weather.windSpeed;
        weatherCondition = getWeatherCondition(weather.weatherCode);
        isDay = weather.isDay;
        hourlyForecast = weather.hourlyForecast;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage = _errorMessage(error, action: 'Weather request');
        isLoading = false;
      });
      debugPrint(error.toString());
    }
  }

  Future<void> searchCity() async {
    final query = _cityController.text.trim();
    _retryCitySearch = true;
    if (query.isEmpty) {
      setState(() {
        errorMessage = 'Enter a city name to search.';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final results = await _weatherService.searchCities(query);
      if (!mounted) return;
      final location = results.length == 1
          ? results.first
          : await _chooseCity(results);
      if (!mounted) return;
      if (location == null) {
        setState(() {
          isLoading = false;
        });
        return;
      }

      if (!mounted) return;
      setState(() {
        latitude = location.latitude;
        longitude = location.longitude;
        cityName = location.displayName;
        _cityController.text = location.name;
      });
      await fetchWeather();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage = _errorMessage(error, action: 'City search');
        isLoading = false;
      });
      debugPrint(error.toString());
    }
  }

  Future<CityLocation?> _chooseCity(List<CityLocation> locations) {
    return showDialog<CityLocation>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose a city'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final location in locations)
                ListTile(
                  key: ValueKey(
                    'city-option-${location.latitude}-${location.longitude}',
                  ),
                  title: Text(location.displayName),
                  onTap: () => Navigator.pop(context, location),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _errorMessage(Object error, {required String action}) {
    if (error is TimeoutException) {
      return '$action timed out. Please try again.';
    }
    if (error is WeatherApiException) return error.message;
    if (error is FormatException || error is TypeError) {
      return '$action returned invalid data.';
    }
    if (error is http.ClientException) {
      return 'Could not connect to the weather service. Check your connection.';
    }
    return '$action failed: $error';
  }

  String getWeatherCondition(int code) {
    if (code == 0) return "Clear Sky";
    if (code >= 1 && code <= 3) return "Partly Cloudy";
    if (code == 45 || code == 48) return "Foggy";
    if (code >= 51 && code <= 67) return "Rainy";
    if ((code >= 71 && code <= 77) || code == 85 || code == 86) {
      return "Snowy";
    }
    if (code >= 80 && code <= 82) return "Rain Showers";
    if (code >= 95 && code <= 99) return "Thunderstorm";
    return "Unknown";
  }

  WeatherAnimationType get animationType {
    if (weatherCondition == 'Unknown') return WeatherAnimationType.unknown;
    if (weatherCondition == 'Snowy') return WeatherAnimationType.snow;
    if (weatherCondition == 'Foggy') return WeatherAnimationType.fog;
    if (weatherCondition == 'Rainy' ||
        weatherCondition == 'Rain Showers' ||
        weatherCondition == 'Thunderstorm') {
      return isDay
          ? WeatherAnimationType.rainDay
          : WeatherAnimationType.rainNight;
    }
    if (windSpeed >= 30) return WeatherAnimationType.wind;
    if (weatherCondition == 'Partly Cloudy') {
      return isDay
          ? WeatherAnimationType.cloudyDay
          : WeatherAnimationType.cloudyNight;
    }
    return isDay ? WeatherAnimationType.sunny : WeatherAnimationType.moon;
  }

  IconData getHourlyIcon(int code, bool hourlyIsDay) {
    if ((code >= 71 && code <= 77) || code == 85 || code == 86) {
      return Icons.ac_unit;
    }
    if (code == 45 || code == 48) return Icons.blur_on;
    if (code >= 51 && code <= 67 || (code >= 80 && code <= 82)) {
      return Icons.grain;
    }
    if (code >= 95 && code <= 99) return Icons.thunderstorm;
    if (code >= 1 && code <= 3) {
      return hourlyIsDay ? Icons.wb_cloudy : Icons.cloud;
    }
    if (code == 0) {
      return hourlyIsDay ? Icons.wb_sunny : Icons.nightlight_round;
    }
    return Icons.help_outline;
  }

  Widget _buildCitySearch() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            key: const Key('city-search-field'),
            controller: _cityController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => searchCity(),
            decoration: const InputDecoration(
              hintText: 'Enter a city',
              prefixIcon: Icon(Icons.location_city),
              border: OutlineInputBorder(),
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          key: const Key('city-search-button'),
          tooltip: 'Search city',
          onPressed: searchCity,
          icon: const Icon(Icons.search),
        ),
      ],
    );
  }

  String _hourLabel(HourlyWeather hour) {
    if (hour.offsetHours == 0) return 'Now';
    return hour.offsetHours < 0
        ? '${hour.offsetHours.abs()}h ago'
        : '+${hour.offsetHours}h';
  }

  String _formatHour(DateTime time) {
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final period = time.hour < 12 ? 'AM' : 'PM';
    return '$hour $period';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101D36),
      appBar: AppBar(
        title: const Text("Weather App"),
        centerTitle: true,
        backgroundColor: Colors.transparent,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
          ? Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF1E88E5), Color(0xFF101D36)],
                ),
              ),
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildCitySearch(),
                      const SizedBox(height: 24),
                      const Icon(Icons.cloud_off, size: 80),
                      const SizedBox(height: 16),
                      Text(errorMessage!, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _retryCitySearch ? searchCity : fetchWeather,
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF1E88E5), Color(0xFF101D36)],
                ),
              ),
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildCitySearch(),
                      const SizedBox(height: 20),
                      Text(
                        key: const Key('city-name'),
                        cityName,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 25),
                      WeatherAnimation(type: animationType),
                      Text(
                        "${temperature.toStringAsFixed(1)}°C",
                        style: const TextStyle(
                          fontSize: 65,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        weatherCondition,
                        style: const TextStyle(fontSize: 22),
                      ),
                      const SizedBox(height: 40),
                      Text("Feels Like: ${feelsLike.toStringAsFixed(1)}°C"),
                      const SizedBox(height: 15),
                      Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text('Humidity: $humidity%'),
                        ),
                      ),
                      const SizedBox(height: 15),
                      Text("Wind Speed: $windSpeed km/h"),
                      const SizedBox(height: 28),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Hourly weather · 12 hours before and after',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 128,
                        child: ListView.builder(
                          key: const Key('hourly-forecast-list'),
                          scrollDirection: Axis.horizontal,
                          itemCount: hourlyForecast.length,
                          itemBuilder: (context, index) {
                            final hour = hourlyForecast[index];
                            return Card(
                              key: ValueKey(
                                'hourly-weather-${hour.offsetHours}',
                              ),
                              margin: const EdgeInsets.only(right: 8),
                              child: SizedBox(
                                width: 82,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 10,
                                  ),
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        _hourLabel(hour),
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      Icon(
                                        getHourlyIcon(
                                          hour.weatherCode,
                                          hour.isDay,
                                        ),
                                        size: 24,
                                      ),
                                      Text(
                                        '${hour.temperature.toStringAsFixed(0)}°',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        _formatHour(hour.time),
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 30),
                      ElevatedButton(
                        onPressed: fetchWeather,
                        child: const Text("Refresh Weather"),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
