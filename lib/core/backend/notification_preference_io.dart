import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<File> _file() async {
  final directory = await getApplicationDocumentsDirectory();
  return File('${directory.path}/pet_search_notifications.txt');
}

Future<bool> readNotificationPreference() async {
  final file = await _file();
  if (!await file.exists()) return true;
  return (await file.readAsString()).trim() != '0';
}

Future<void> writeNotificationPreference(bool enabled) async {
  final file = await _file();
  await file.writeAsString(enabled ? '1' : '0');
}
