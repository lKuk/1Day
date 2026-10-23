import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../models/person.dart';

class BackupService {
  static const _format = 'bday_reminder_backup';

  /// Сохраняет резервную копию в выбранное пользователем место.
  /// Возвращает путь или null, если пользователь отменил.
  static Future<String?> export(List<Person> people) async {
    final now = DateTime.now();
    final json = const JsonEncoder.withIndent('  ').convert({
      'format': _format,
      'version': 1,
      'exportedAt': now.toIso8601String(),
      'people': people.map((p) => p.toJson()).toList(),
    });
    String two(int v) => v.toString().padLeft(2, '0');
    final name = 'birthdays_${now.year}-${two(now.month)}-${two(now.day)}.json';
    return FilePicker.platform.saveFile(
      dialogTitle: 'Сохранить резервную копию',
      fileName: name,
      bytes: Uint8List.fromList(utf8.encode(json)),
    );
  }

  /// Выбирает файл и разбирает его. null — пользователь отменил выбор.
  /// Бросает [FormatException], если файл не является резервной копией.
  static Future<List<Person>?> pickAndParse() async {
    final res =
        await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
    if (res == null || res.files.isEmpty) return null;
    final f = res.files.single;
    final bytes = f.bytes ??
        (f.path != null ? await File(f.path!).readAsBytes() : null);
    if (bytes == null) throw const FormatException('Не удалось прочитать файл');

    try {
      final data = jsonDecode(utf8.decode(bytes));
      final list = data is Map ? data['people'] : data;
      if (list is! List) throw const FormatException('Нет списка людей');
      return list
          .map((e) => Person.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } on FormatException {
      rethrow;
    } catch (e) {
      throw FormatException('Файл повреждён или имеет неверный формат ($e)');
    }
  }
}
