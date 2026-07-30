import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'weather_api.dart';

class CityStore {
  static const _key = 'saved_cities';

  static Future<List<City>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return _defaults();
    final list = jsonDecode(raw) as List<dynamic>;
    return list.map((e) => City.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<void> save(List<City> cities) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(cities.map((c) => c.toJson()).toList());
    await prefs.setString(_key, raw);
  }

  // Starter cities on first launch.
  static List<City> _defaults() => [
        City(name: 'Veghel', country: 'Нидерланды', lat: 51.616, lon: 5.545),
        City(name: 'Brussels', country: 'Бельгия', lat: 50.833, lon: 4.333),
        City(name: 'Пятигорск', country: 'Россия', lat: 44.041, lon: 43.058),
      ];
}
