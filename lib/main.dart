import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'weather_api.dart';
import 'city_store.dart';
import 'add_city.dart';
import 'city_detail.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ru');
  runApp(const WeatherApp());
}

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Погода по городам',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<City> _cities = [];
  final Map<String, Weather?> _weather = {};
  final Map<String, bool> _loading = {};
  bool _initialLoading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final cities = await CityStore.load();
    setState(() {
      _cities = cities;
      _initialLoading = false;
    });
    for (final c in cities) {
      _loadWeather(c);
    }
  }

  Future<void> _loadWeather(City city) async {
    setState(() => _loading[city.id] = true);
    try {
      final w = await WeatherApi.fetchWeather(city);
      setState(() {
        _weather[city.id] = w;
        _loading[city.id] = false;
      });
    } catch (_) {
      setState(() {
        _weather[city.id] = null;
        _loading[city.id] = false;
      });
    }
  }

  Future<void> _addCity() async {
    final city = await Navigator.push<City>(
      context,
      MaterialPageRoute(builder: (_) => const AddCityScreen()),
    );
    if (city == null) return;
    if (_cities.any((c) => c.id == city.id)) return; // no duplicates
    setState(() => _cities.add(city));
    await CityStore.save(_cities);
    _loadWeather(city);
  }

  Future<void> _removeCity(City city) async {
    setState(() {
      _cities.removeWhere((c) => c.id == city.id);
      _weather.remove(city.id);
    });
    await CityStore.save(_cities);
  }

  Future<void> _refreshAll() async {
    for (final c in _cities) {
      await _loadWeather(c);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Погода'),
        actions: [
          IconButton(onPressed: _refreshAll, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _initialLoading
          ? const Center(child: CircularProgressIndicator())
          : _cities.isEmpty
              ? const Center(
                  child: Text('Нет городов.\nНажмите + чтобы добавить.',
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)))
              : RefreshIndicator(
                  onRefresh: _refreshAll,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _cities.length,
                    itemBuilder: (_, i) => _cityCard(_cities[i]),
                  ),
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addCity,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _cityCard(City city) {
    final w = _weather[city.id];
    final loading = _loading[city.id] ?? false;
    final info = w != null ? WeatherInfo.fromCode(w.weatherCode) : null;

    return Dismissible(
      key: ValueKey(city.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => _removeCity(city),
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          onTap: w == null
              ? null
              : () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => CityDetailScreen(city: city)),
                  ),
          leading: Text(info?.emoji ?? '⏳', style: const TextStyle(fontSize: 40)),
          title: Text(city.name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          subtitle: Text(loading
              ? 'Загрузка...'
              : w == null
                  ? 'Ошибка загрузки'
                  : '${info!.description} · ${city.country}'),
          trailing: w == null
              ? (loading
                  ? const SizedBox(
                      width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: () => _loadWeather(city)))
              : Text('${w.currentTemp.round()}°',
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}
