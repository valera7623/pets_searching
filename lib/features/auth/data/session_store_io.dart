import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<File> _file() async {
  final directory = await getApplicationDocumentsDirectory();
  return File('${directory.path}/pet_search_session.json');
}

Future<String?> readSession() async {
  final file = await _file();
  if (!await file.exists()) return null;
  return file.readAsString();
}

Future<void> writeSession(String? value) async {
  final file = await _file();
  if (value == null) {
    if (await file.exists()) await file.delete();
    return;
  }
  await file.writeAsString(value);
}
