import 'package:material_ui/material_ui.dart';

enum WeatherCondition {
  clear,
  mainlyClear,
  partlyCloudy,
  overcast,
  fog,
  rain,
  snow,
  rainShowers,
  thunderstorm,
  unknown,
}

class WeatherCodeUtils {
  static WeatherCondition conditionFor(int code) {
    if (code == 0) return WeatherCondition.clear;
    if (code == 1) return WeatherCondition.mainlyClear;
    if (code == 2) return WeatherCondition.partlyCloudy;
    if (code == 3) return WeatherCondition.overcast;
    if (code == 45 || code == 48) return WeatherCondition.fog;
    if (code >= 51 && code <= 67) return WeatherCondition.rain;
    if ((code >= 71 && code <= 77) || code == 85 || code == 86) {
      return WeatherCondition.snow;
    }
    if (code >= 80 && code <= 82) return WeatherCondition.rainShowers;
    if (code >= 95 && code <= 99) return WeatherCondition.thunderstorm;
    return WeatherCondition.unknown;
  }

  static String labelFor(int code) {
    return switch (conditionFor(code)) {
      WeatherCondition.clear => 'Clear Sky',
      WeatherCondition.mainlyClear => 'Mainly Clear',
      WeatherCondition.partlyCloudy => 'Partly Cloudy',
      WeatherCondition.overcast => 'Overcast',
      WeatherCondition.fog => 'Foggy',
      WeatherCondition.rain => 'Rainy',
      WeatherCondition.snow => 'Snowy',
      WeatherCondition.rainShowers => 'Rain Showers',
      WeatherCondition.thunderstorm => 'Thunderstorm',
      WeatherCondition.unknown => 'Unknown',
    };
  }

  static IconData hourlyIconFor(int code, {required bool isDay}) {
    return switch (conditionFor(code)) {
      WeatherCondition.clear => isDay ? Icons.wb_sunny : Icons.nightlight_round,
      WeatherCondition.mainlyClear =>
        isDay ? Icons.wb_sunny : Icons.nightlight_round,
      WeatherCondition.partlyCloudy => isDay ? Icons.wb_cloudy : Icons.cloud,
      WeatherCondition.overcast => Icons.cloud,
      WeatherCondition.fog => Icons.blur_on,
      WeatherCondition.rain || WeatherCondition.rainShowers => Icons.grain,
      WeatherCondition.snow => Icons.ac_unit,
      WeatherCondition.thunderstorm => Icons.thunderstorm,
      WeatherCondition.unknown => Icons.help_outline,
    };
  }
}
