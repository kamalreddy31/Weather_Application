import 'package:material_ui/material_ui.dart';

import '../models/weather_model.dart';
import '../utils/weather_code_utils.dart';

class HourlyForecastList extends StatelessWidget {
  final List<HourlyWeatherModel> forecast;

  const HourlyForecastList({super.key, required this.forecast});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Hourly forecast',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Past 12 hours · Next 12 hours',
          style: TextStyle(color: Color(0xFFB7C7DA), fontSize: 12),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 128,
          child: ListView.builder(
            key: const Key('hourly-forecast-list'),
            scrollDirection: Axis.horizontal,
            itemCount: forecast.length,
            itemBuilder: (context, index) {
              final hour = forecast[index];
              return Card(
                key: ValueKey('hourly-weather-${hour.offsetHours}'),
                color: const Color(0x20FFFFFF),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: const BorderSide(color: Color(0x30FFFFFF)),
                ),
                margin: const EdgeInsets.only(right: 9),
                child: SizedBox(
                  width: 82,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 10,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _hourLabel(hour),
                          style: const TextStyle(
                            color: Color(0xFFCAD7E8),
                            fontSize: 12,
                          ),
                        ),
                        Icon(
                          WeatherCodeUtils.hourlyIconFor(
                            hour.weatherCode,
                            isDay: hour.isDay,
                          ),
                          size: 24,
                          color: const Color(0xFF9BE7FF),
                        ),
                        Text(
                          '${hour.temperature.toStringAsFixed(0)}°',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          _formatHour(hour.time),
                          style: const TextStyle(
                            color: Color(0xFFB7C7DA),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  String _hourLabel(HourlyWeatherModel hour) {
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
}
