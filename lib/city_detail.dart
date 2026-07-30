import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'weather_api.dart';

class CityDetailScreen extends StatefulWidget {
  final City city;
  const CityDetailScreen({super.key, required this.city});

  @override
  State<CityDetailScreen> createState() => _CityDetailScreenState();
}

class _CityDetailScreenState extends State<CityDetailScreen> {
  Weather? _weather;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final w = await WeatherApi.fetchWeather(widget.city);
      setState(() {
        _weather = w;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.city.name)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Не удалось загрузить: $_error',
                      textAlign: TextAlign.center),
                ))
              : _buildContent(),
    );
  }

  Widget _buildContent() {
    final w = _weather!;
    final info = WeatherInfo.fromCode(w.weatherCode);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: Column(
            children: [
              Text(info.emoji, style: const TextStyle(fontSize: 72)),
              Text('${w.currentTemp.round()}°',
                  style: const TextStyle(fontSize: 56, fontWeight: FontWeight.bold)),
              Text(info.description, style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 4),
              Text('Ощущается как ${w.feelsLike.round()}°  ·  ветер ${w.windSpeed.round()} км/ч',
                  style: TextStyle(color: Colors.grey.shade600)),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text('Прогноз на 7 дней',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...w.daily.map((d) {
          final di = WeatherInfo.fromCode(d.weatherCode);
          final dayName = DateFormat.EEEE('ru').format(d.date);
          final dateStr = DateFormat.MMMd('ru').format(d.date);
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Text(di.emoji, style: const TextStyle(fontSize: 28)),
              title: Text(dayName[0].toUpperCase() + dayName.substring(1)),
              subtitle: Text('$dateStr · ${di.description}'),
              trailing: Text('${d.tempMax.round()}° / ${d.tempMin.round()}°',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
            ),
          );
        }),
      ],
    );
  }
}
