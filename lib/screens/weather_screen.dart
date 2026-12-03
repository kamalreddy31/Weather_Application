import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../models/weather_model.dart';
import '../services/location_service.dart';
import '../services/weather_service.dart';
import '../utils/weather_code_utils.dart';
import '../widgets/city_search_field.dart';
import '../widgets/daily_forecast_list.dart';
import '../widgets/hourly_forecast_list.dart';
import '../widgets/weather_animation.dart';
import '../widgets/weather_metric_card.dart';

class WeatherScreen extends StatefulWidget {
  final http.Client? client;
  final CurrentLocationProvider? locationProvider;

  const WeatherScreen({super.key, this.client, this.locationProvider});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  late final http.Client _client;
  late final bool _ownsClient;
  late final CurrentLocationProvider _locationProvider;
  late final WeatherService _weatherService;
  final TextEditingController _cityController = TextEditingController(
    text: 'Hyderabad',
  );
  Timer? _citySearchDebounce;
  int _citySearchGeneration = 0;
  int _animationRevision = 0;
  List<CityLocationModel> _citySuggestions = [];
  String? _citySuggestionQuery;
  bool _isSearchingCities = false;
  String? _citySuggestionMessage;

  double latitude = 17.3850;
  double longitude = 78.4867;
  String cityName = 'Hyderabad';
  WeatherModel? weather;
  bool isLoading = true;
  String? errorMessage;
  bool _retryCitySearch = false;
  bool _isGettingLocation = false;

  @override
  void initState() {
    super.initState();
    _ownsClient = widget.client == null;
    _client = widget.client ?? http.Client();
    _locationProvider =
        widget.locationProvider ?? const GeolocatorLocationService();
    _weatherService = WeatherService(_client);
    fetchWeather();
  }

  @override
  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
    _citySearchDebounce?.cancel();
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
      final result = await _weatherService.fetchWeather(
        latitude: latitude,
        longitude: longitude,
      );
      if (!mounted) return;
      setState(() {
        if (weather != null &&
            _animationType(weather!) != _animationType(result)) {
          _animationRevision++;
        }
        weather = result;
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

  void _onCityQueryChanged(String value) {
    _citySearchDebounce?.cancel();
    final generation = ++_citySearchGeneration;
    final query = value.trim();

    if (query.length < 2) {
      setState(() {
        _citySuggestions = [];
        _citySuggestionQuery = null;
        _isSearchingCities = false;
        _citySuggestionMessage = query.isEmpty
            ? null
            : 'Type at least 2 characters to search.';
        errorMessage = null;
      });
      return;
    }

    setState(() {
      _citySuggestions = [];
      _citySuggestionQuery = null;
      _isSearchingCities = true;
      _citySuggestionMessage = null;
      errorMessage = null;
    });
    _citySearchDebounce = Timer(
      const Duration(milliseconds: 350),
      () => _loadCitySuggestions(query, generation),
    );
  }

  Future<void> _loadCitySuggestions(String query, int generation) async {
    try {
      final results = await _weatherService.searchCities(query);
      if (!mounted || generation != _citySearchGeneration) return;
      setState(() {
        _citySuggestions = results;
        _citySuggestionQuery = results.isEmpty ? null : query;
        _isSearchingCities = false;
        _citySuggestionMessage = results.isEmpty
            ? 'No cities found for "$query".'
            : null;
        errorMessage = null;
      });
    } catch (error) {
      if (!mounted || generation != _citySearchGeneration) return;
      setState(() {
        _citySuggestions = [];
        _citySuggestionQuery = null;
        _isSearchingCities = false;
        _citySuggestionMessage = _errorMessage(
          error,
          action: 'City suggestions',
        );
        errorMessage = null;
      });
      debugPrint(error.toString());
    }
  }

  Future<void> searchCity() async {
    _citySearchDebounce?.cancel();
    _citySearchGeneration++;
    final query = _cityController.text.trim();
    final cachedSuggestions =
        _citySuggestionQuery == query && _citySuggestions.isNotEmpty
        ? _citySuggestions
        : null;
    _retryCitySearch = true;
    if (query.isEmpty) {
      setState(() {
        _citySuggestions = [];
        _citySuggestionQuery = null;
        _isSearchingCities = false;
        _citySuggestionMessage = 'Enter a city name to search.';
        errorMessage = null;
        isLoading = false;
      });
      return;
    }
    if (query.length < 2) {
      setState(() {
        _citySuggestions = [];
        _citySuggestionQuery = null;
        _isSearchingCities = false;
        _citySuggestionMessage = 'Type at least 2 characters to search.';
        errorMessage = null;
        isLoading = false;
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
      _citySuggestions = [];
      _citySuggestionQuery = null;
      _isSearchingCities = false;
      _citySuggestionMessage = null;
    });

    try {
      final results =
          cachedSuggestions ?? await _weatherService.searchCities(query);
      if (!mounted) return;
      if (results.isEmpty) {
        setState(() {
          errorMessage = 'No cities found for "$query".';
          isLoading = false;
        });
        return;
      }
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

      await _selectCity(location);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage = _errorMessage(error, action: 'City search');
        isLoading = false;
      });
      debugPrint(error.toString());
    }
  }

  Future<void> _selectCity(CityLocationModel location) async {
    _citySearchDebounce?.cancel();
    _citySearchGeneration++;
    setState(() {
      latitude = location.latitude;
      longitude = location.longitude;
      cityName = location.displayName;
      _cityController.text = location.name;
      _citySuggestions = [];
      _citySuggestionQuery = null;
      _isSearchingCities = false;
      _citySuggestionMessage = null;
      errorMessage = null;
    });
    await fetchWeather();
  }

  Future<void> _useCurrentLocation() async {
    if (_isGettingLocation) return;
    setState(() {
      _isGettingLocation = true;
    });

    try {
      final location = await _locationProvider.getCurrentCity();
      if (!mounted) return;
      setState(() {
        _isGettingLocation = false;
      });
      await _selectCity(location);
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _isGettingLocation = false;
      });
      _showLocationMessage('Location request timed out. Please try again.');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isGettingLocation = false;
      });
      debugPrint(error.toString());
      await _handleLocationError(error);
    }
  }

  Future<void> _handleLocationError(Object error) async {
    if (error is! LocationServiceException) {
      _showLocationMessage('Could not get your current location.');
      return;
    }

    switch (error.reason) {
      case LocationFailure.permissionDenied:
        _showLocationMessage(
          'Location permission was denied. Allow access to use your current location.',
        );
        return;
      case LocationFailure.permissionPermanentlyDenied:
        await _showLocationSettingsDialog(
          'Location permission is blocked. Enable it in app settings to use your current location.',
          buttonLabel: 'Open app settings',
          openSettings: _locationProvider.openAppSettings,
        );
        return;
      case LocationFailure.servicesDisabled:
        await _showLocationSettingsDialog(
          'Location services are turned off. Enable them to find nearby weather.',
          buttonLabel: 'Open location settings',
          openSettings: _locationProvider.openLocationSettings,
        );
        return;
      case LocationFailure.permissionUnavailable:
        _showLocationMessage('Location permission is not available.');
        return;
      case LocationFailure.cityNameUnavailable:
        _showLocationMessage(
          'Your coordinates were found, but the city name could not be determined.',
        );
        return;
      case LocationFailure.unsupportedPlatform:
        _showLocationMessage(
          'Detected city lookup is not supported on this platform. Search for a city instead.',
        );
        return;
    }
  }

  Future<void> _showLocationSettingsDialog(
    String message, {
    required String buttonLabel,
    required Future<bool> Function() openSettings,
  }) async {
    final openSettingsRequested = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Location access needed'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Not now'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(buttonLabel),
          ),
        ],
      ),
    );
    if (!mounted || openSettingsRequested != true) return;

    try {
      final opened = await openSettings();
      if (!opened && mounted) {
        _showLocationMessage('Could not open settings on this device.');
      }
    } catch (error) {
      if (!mounted) return;
      debugPrint(error.toString());
      _showLocationMessage('Could not open settings on this device.');
    }
  }

  void _showLocationMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _buildCitySearchField() {
    return CitySearchField(
      controller: _cityController,
      onSearch: searchCity,
      onChanged: _onCityQueryChanged,
      onSuggestionSelected: _selectCity,
      suggestions: _citySuggestions,
      isSearching: _isSearchingCities,
      suggestionMessage: _citySuggestionMessage,
    );
  }

  Future<CityLocationModel?> _chooseCity(List<CityLocationModel> locations) {
    return showDialog<CityLocationModel>(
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

  WeatherAnimationType _animationType(WeatherModel current) {
    final condition = WeatherCodeUtils.conditionFor(current.weatherCode);
    if (condition == WeatherCondition.unknown) {
      return WeatherAnimationType.unknown;
    }
    if (condition == WeatherCondition.snow) return WeatherAnimationType.snow;
    if (condition == WeatherCondition.fog) return WeatherAnimationType.fog;
    if (condition == WeatherCondition.rain ||
        condition == WeatherCondition.rainShowers ||
        condition == WeatherCondition.thunderstorm) {
      return current.isDay
          ? WeatherAnimationType.rainDay
          : WeatherAnimationType.rainNight;
    }
    if (current.windSpeed >= 30) return WeatherAnimationType.wind;
    if (condition == WeatherCondition.partlyCloudy) {
      return current.isDay
          ? WeatherAnimationType.cloudyDay
          : WeatherAnimationType.cloudyNight;
    }
    if (condition == WeatherCondition.overcast) {
      return current.isDay
          ? WeatherAnimationType.cloudyDay
          : WeatherAnimationType.cloudyNight;
    }
    return current.isDay
        ? WeatherAnimationType.sunny
        : WeatherAnimationType.moon;
  }

  Widget _buildErrorView() {
    return Container(
      decoration: _backgroundDecoration,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildCitySearchField(),
                  const SizedBox(height: 32),
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 72,
                    color: Color(0xFF9BE7FF),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                  const SizedBox(height: 22),
                  ElevatedButton.icon(
                    onPressed: _retryCitySearch ? searchCity : fetchWeather,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Try Again'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWeatherView(WeatherModel current) {
    return Container(
      decoration: _backgroundDecoration,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        color: Color(0xFF9BE7FF),
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          cityName,
                          key: const Key('city-name'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const Key('current-location-button'),
                        tooltip: 'Use current location',
                        onPressed: _isGettingLocation
                            ? null
                            : _useCurrentLocation,
                        icon: _isGettingLocation
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF9BE7FF),
                                ),
                              )
                            : const Icon(Icons.my_location_rounded),
                        color: const Color(0xFF9BE7FF),
                      ),
                      IconButton(
                        tooltip: 'Refresh weather',
                        onPressed: fetchWeather,
                        icon: const Icon(Icons.refresh_rounded),
                        color: const Color(0xFFCAD7E8),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildCitySearchField(),
                  const SizedBox(height: 18),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 450),
                    child: WeatherAnimation(
                      key: ValueKey(
                        '$_animationRevision-${_animationType(current).name}',
                      ),
                      type: _animationType(current),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${current.temperature.toStringAsFixed(1)}°C',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 76,
                      height: 1,
                      letterSpacing: -2,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    WeatherCodeUtils.labelFor(current.weatherCode),
                    key: const Key('current-weather-condition'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x20FFFFFF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Feels like ${current.feelsLike.toStringAsFixed(1)}°C',
                        style: const TextStyle(
                          color: Color(0xFFE0EAF5),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: WeatherMetricCard(
                          key: const Key('weather-metric-humidity'),
                          icon: Icons.water_drop_rounded,
                          label: 'Humidity',
                          value: '${current.humidity}%',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: WeatherMetricCard(
                          key: const Key('weather-metric-wind'),
                          icon: Icons.air_rounded,
                          label: 'Wind',
                          value: '${current.windSpeed.toStringAsFixed(1)} km/h',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: WeatherMetricCard(
                          key: const Key('weather-metric-uv'),
                          icon: Icons.wb_sunny_outlined,
                          label: 'UV index',
                          value: current.uvIndex.toStringAsFixed(1),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  HourlyForecastList(forecast: current.hourlyForecast),
                  const SizedBox(height: 28),
                  DailyForecastList(forecast: current.dailyForecast),
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.center,
                    child: TextButton.icon(
                      onPressed: fetchWeather,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Refresh Weather'),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFCAD7E8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  BoxDecoration get _backgroundDecoration => const BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF173F70), Color(0xFF0B2341), Color(0xFF071529)],
      stops: [0, 0.48, 1],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final current = weather;
    return Scaffold(
      backgroundColor: const Color(0xFF071529),
      body: isLoading
          ? Container(
              decoration: _backgroundDecoration,
              child: const Center(
                child: CircularProgressIndicator(color: Color(0xFF9BE7FF)),
              ),
            )
          : errorMessage != null
          ? _buildErrorView()
          : _buildWeatherView(current!),
    );
  }
}
