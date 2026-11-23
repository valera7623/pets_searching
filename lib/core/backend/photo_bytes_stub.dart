import 'dart:typed_data';

import 'package:searching_for_pets/core/backend/photo_data_url.dart';

Future<Uint8List?> readPhotoBytesImpl(String source) async {
  return decodeDataUrl(source);
}
