import 'dart:io';
import 'dart:typed_data';

import 'package:searching_for_pets/core/backend/photo_data_url.dart';

Future<Uint8List?> readPhotoBytesImpl(String source) async {
  final decoded = decodeDataUrl(source);
  if (decoded != null) return decoded;
  final file = File(source);
  if (!await file.exists()) return null;
  return file.readAsBytes();
}
