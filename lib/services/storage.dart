import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/person.dart';
import '../models/settings.dart';

/// Хранит данные в JSON-файлах. Файлы (а не кэширующие prefs) нужны, чтобы
/// UI и фоновая задача всегда видели актуальные данные друг друга.
class Storage {
  static const _peopleFile = 'people.json';
  static const _stateFile = 'notify_state.json';
  static const _settingsFile = 'settings.json';

  static Future<File> _file(String name) async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$name');
  }

  static Future<dynamic> _read(String name) async {
    final f = await _file(name);
    if (!await f.exists()) return null;
    try {
      return jsonDecode(await f.readAsString());
    } catch (_) {
      return null;
    }
  }

  static Future<void> _write(String name, Object data) async {
    final f = await _file(name);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode(data), flush: true);
    await tmp.rename(f.path);
  }

  static Future<List<Person>> loadPeople() async {
    final data = await _read(_peopleFile);
    if (data is! List) return [];
    final result = <Person>[];
    for (final item in data) {
      try {
        result.add(Person.fromJson(Map<String, dynamic>.from(item as Map)));
      } catch (_) {}
    }
    return result;
  }

  static Future<void> savePeople(List<Person> people) =>
      _write(_peopleFile, people.map((p) => p.toJson()).toList());

  static Future<AppSettings> loadSettings() async {
    final data = await _read(_settingsFile);
    return data is Map
        ? AppSettings.fromJson(Map<String, dynamic>.from(data))
        : const AppSettings();
  }

  static Future<void> saveSettings(AppSettings settings) =>
      _write(_settingsFile, settings.toJson());

  static Future<Map<String, dynamic>> loadState() async {
    final data = await _read(_stateFile);
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  static Future<void> saveState(Map<String, dynamic> state) =>
      _write(_stateFile, state);
}
