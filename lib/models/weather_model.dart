import 'dart:math' as math;

class HourlyWeatherModel {
  final DateTime time;
  final double temperature;
  final int weatherCode;
  final bool isDay;
  final int offsetHours;

  const HourlyWeatherModel({
    required this.time,
    required this.temperature,
    required this.weatherCode,
    required this.isDay,
    required this.offsetHours,
  });
}

class DailyWeatherModel {
  final DateTime date;
  final double minTemperature;
  final double maxTemperature;
  final int weatherCode;

  const DailyWeatherModel({
    required this.date,
    required this.minTemperature,
    required this.maxTemperature,
    required this.weatherCode,
  });
}

class WeatherModel {
  final double temperature;
  final double feelsLike;
  final int humidity;
  final double windSpeed;
  final double uvIndex;
  final int weatherCode;
  final bool isDay;
  final List<HourlyWeatherModel> hourlyForecast;
  final List<DailyWeatherModel> dailyForecast;

  const WeatherModel({
    required this.temperature,
    required this.feelsLike,
    required this.humidity,
    required this.windSpeed,
    required this.uvIndex,
    required this.weatherCode,
    required this.isDay,
    required this.hourlyForecast,
    required this.dailyForecast,
  });

  factory WeatherModel.fromJson(Map<String, dynamic> json) {
    final current = json['current'];
    if (current is! Map<String, dynamic>) {
      throw const FormatException('Weather response is missing current data.');
    }

    final currentTime = DateTime.parse(_requiredString(current, 'time'));
    return WeatherModel(
      temperature: _requiredNumber(current, 'temperature_2m').toDouble(),
      feelsLike: _requiredNumber(current, 'apparent_temperature').toDouble(),
      humidity: _requiredNumber(current, 'relative_humidity_2m').toInt(),
      windSpeed: _requiredNumber(current, 'wind_speed_10m').toDouble(),
      uvIndex: _requiredNumber(current, 'uv_index').toDouble(),
      weatherCode: _requiredNumber(current, 'weather_code').toInt(),
      isDay: _requiredNumber(current, 'is_day').toInt() == 1,
      hourlyForecast: _parseHourlyForecast(json['hourly'], currentTime),
      dailyForecast: _parseDailyForecast(json['daily'], currentTime),
    );
  }

  static List<HourlyWeatherModel> _parseHourlyForecast(
    dynamic hourlyData,
    DateTime currentTime,
  ) {
    if (hourlyData is! Map<String, dynamic>) {
      throw const FormatException('Hourly forecast data is missing.');
    }

    final times = hourlyData['time'];
    final temperatures = hourlyData['temperature_2m'];
    final weatherCodes = hourlyData['weather_code'];
    final dayFlags = hourlyData['is_day'];
    if (times is! List ||
        temperatures is! List ||
        weatherCodes is! List ||
        dayFlags is! List ||
        times.isEmpty ||
        times.length != temperatures.length ||
        times.length != weatherCodes.length ||
        times.length != dayFlags.length) {
      throw const FormatException('Hourly forecast data is incomplete.');
    }

    var currentIndex = 0;
    var smallestDifference = DateTime.parse(_listString(times, 0))
        .difference(currentTime)
        .inSeconds
        .abs();
    for (var index = 1; index < times.length; index++) {
      final time = DateTime.parse(_listString(times, index));
      final difference = time.difference(currentTime).inSeconds.abs();
      if (difference < smallestDifference) {
        smallestDifference = difference;
        currentIndex = index;
      }
    }

    final startIndex = currentIndex > 12 ? currentIndex - 12 : 0;
    final endIndex = math.min(currentIndex + 13, times.length);
    return List.generate(endIndex - startIndex, (index) {
      final hourlyIndex = startIndex + index;
      return HourlyWeatherModel(
        time: DateTime.parse(_listString(times, hourlyIndex)),
        temperature: _listNumber(temperatures, hourlyIndex).toDouble(),
        weatherCode: _listNumber(weatherCodes, hourlyIndex).toInt(),
        isDay: _listNumber(dayFlags, hourlyIndex).toInt() == 1,
        offsetHours: hourlyIndex - currentIndex,
      );
    });
  }

  static List<DailyWeatherModel> _parseDailyForecast(
    dynamic dailyData,
    DateTime currentTime,
  ) {
    if (dailyData is! Map<String, dynamic>) {
      throw const FormatException('Daily forecast data is missing.');
    }

    final dates = dailyData['time'];
    final minTemperatures = dailyData['temperature_2m_min'];
    final maxTemperatures = dailyData['temperature_2m_max'];
    final weatherCodes = dailyData['weather_code'];
    if (dates is! List ||
        minTemperatures is! List ||
        maxTemperatures is! List ||
        weatherCodes is! List ||
        dates.length != minTemperatures.length ||
        dates.length != maxTemperatures.length ||
        dates.length != weatherCodes.length) {
      throw const FormatException('Daily forecast data is incomplete.');
    }

    final today = DateTime(currentTime.year, currentTime.month, currentTime.day);
    final forecast = <DailyWeatherModel>[];
    for (var index = 0; index < dates.length; index++) {
      final date = DateTime.parse(_listString(dates, index));
      if (date.isBefore(today)) continue;
      forecast.add(
        DailyWeatherModel(
          date: date,
          minTemperature: _listNumber(minTemperatures, index).toDouble(),
          maxTemperature: _listNumber(maxTemperatures, index).toDouble(),
          weatherCode: _listNumber(weatherCodes, index).toInt(),
        ),
      );
      if (forecast.length == 7) break;
    }

    if (forecast.length != 7) {
      throw const FormatException('Seven days of forecast data are required.');
    }
    return forecast;
  }
}

class CityLocationModel {
  final String name;
  final String? region;
  final String? country;
  final double latitude;
  final double longitude;

  const CityLocationModel({
    required this.name,
    required this.region,
    required this.country,
    required this.latitude,
    required this.longitude,
  });

  factory CityLocationModel.fromJson(Map<String, dynamic> json) {
    return CityLocationModel(
      name: _requiredString(json, 'name'),
      region: _optionalString(json, 'admin1'),
      country: _optionalString(json, 'country'),
      latitude: _requiredNumber(json, 'latitude').toDouble(),
      longitude: _requiredNumber(json, 'longitude').toDouble(),
    );
  }

  String get displayName => [
    name,
    if (region != null && region!.isNotEmpty) region!,
    if (country != null && country!.isNotEmpty) country!,
  ].join(', ');
}

String _requiredString(Map<String, dynamic> values, String key) {
  final value = values[key];
  if (value is! String || value.isEmpty) {
    throw FormatException('Response is missing "$key".');
  }
  return value;
}

String? _optionalString(Map<String, dynamic> values, String key) {
  final value = values[key];
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('Response field "$key" is invalid.');
  }
  return value;
}

num _requiredNumber(Map<String, dynamic> values, String key) {
  final value = values[key];
  if (value is! num) {
    throw FormatException('Response is missing "$key".');
  }
  return value;
}

String _listString(List<dynamic> values, int index) {
  final value = values[index];
  if (value is! String || value.isEmpty) {
    throw const FormatException('Forecast contains an invalid time.');
  }
  return value;
}

num _listNumber(List<dynamic> values, int index) {
  final value = values[index];
  if (value is! num) {
    throw const FormatException('Forecast contains invalid values.');
  }
  return value;
}
