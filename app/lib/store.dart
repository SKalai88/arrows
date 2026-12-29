import 'dart:convert';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

/// Progress kept on this device.
class Store {
  Store._(this._prefs) {
    level = math.max(1, _prefs.getInt('level') ?? 1);
    top = math.max(level, _prefs.getInt('top') ?? 1);
    sound = _prefs.getBool('sound') ?? true;
    try {
      final saved = jsonDecode(_prefs.getString('stars') ?? '{}') as Map;
      saved.forEach((k, v) => stars[int.parse(k as String)] = v as int);
    } catch (_) {
      stars.clear();
    }
  }

  static Future<Store> open() async =>
      Store._(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;
  late int level;
  late int top;
  late bool sound;
  final Map<int, int> stars = {};

  void save() {
    _prefs.setInt('level', level);
    _prefs.setInt('top', top);
    _prefs.setBool('sound', sound);
    _prefs.setString(
        'stars', jsonEncode(stars.map((k, v) => MapEntry('$k', v))));
  }
}
