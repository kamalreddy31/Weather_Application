import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weather_app/utils/weather_code_utils.dart';

void main() {
  test('maps weather codes to readable conditions', () {
    expect(WeatherCodeUtils.labelFor(0), 'Clear Sky');
    expect(WeatherCodeUtils.labelFor(1), 'Mainly Clear');
    expect(WeatherCodeUtils.labelFor(2), 'Partly Cloudy');
    expect(WeatherCodeUtils.labelFor(3), 'Overcast');
    expect(WeatherCodeUtils.labelFor(45), 'Foggy');
    expect(WeatherCodeUtils.labelFor(61), 'Rainy');
    expect(WeatherCodeUtils.labelFor(85), 'Snowy');
    expect(WeatherCodeUtils.labelFor(95), 'Thunderstorm');
    expect(WeatherCodeUtils.labelFor(1200), 'Unknown');
  });

  test('uses distinct clear-sky icons for day and night', () {
    expect(WeatherCodeUtils.hourlyIconFor(0, isDay: true), Icons.wb_sunny);
    expect(
      WeatherCodeUtils.hourlyIconFor(0, isDay: false),
      Icons.nightlight_round,
    );
  });
}
