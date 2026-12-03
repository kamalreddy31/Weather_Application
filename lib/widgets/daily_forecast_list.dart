import 'package:material_ui/material_ui.dart';

import '../models/weather_model.dart';
import '../utils/weather_code_utils.dart';

class DailyForecastList extends StatelessWidget {
  final List<DailyWeatherModel> forecast;

  const DailyForecastList({super.key, required this.forecast});

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('daily-forecast-list'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '7-day forecast',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        for (var index = 0; index < forecast.length; index++)
          _buildDayCard(forecast[index], index),
      ],
    );
  }

  Widget _buildDayCard(DailyWeatherModel day, int index) {
    return Card(
      key: ValueKey('daily-weather-$index'),
      margin: const EdgeInsets.only(bottom: 8),
      color: const Color(0x20FFFFFF),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0x30FFFFFF)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 66,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    index == 0 ? 'Today' : _weekday(day.date),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    _monthDay(day.date),
                    style: const TextStyle(
                      color: Color(0xFFB7C7DA),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              WeatherCodeUtils.hourlyIconFor(day.weatherCode, isDay: true),
              size: 26,
              color: const Color(0xFF9BE7FF),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                WeatherCodeUtils.labelFor(day.weatherCode),
                style: const TextStyle(color: Color(0xFFE0EAF5)),
              ),
            ),
            Text(
              '${day.maxTemperature.toStringAsFixed(0)}° / '
              '${day.minTemperature.toStringAsFixed(0)}°',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _weekday(DateTime date) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return weekdays[date.weekday - 1];
  }

  String _monthDay(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day.toString().padLeft(2, '0')}';
  }
}
