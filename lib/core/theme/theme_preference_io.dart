import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<File> _file() async {
  final directory = await getApplicationDocumentsDirectory();
  return File('${directory.path}/pet_search_theme.txt');
}

Future<bool> readDarkThemePreference() async {
  final file = await _file();
  if (!await file.exists()) return false;
  return (await file.readAsString()).trim() == 'dark';
}

Future<void> writeDarkThemePreference(bool enabled) async {
  final file = await _file();
  await file.writeAsString(enabled ? 'dark' : 'light');
}
