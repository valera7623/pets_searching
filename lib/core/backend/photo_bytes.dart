import 'dart:typed_data';

import 'package:searching_for_pets/core/backend/photo_bytes_stub.dart'
    if (dart.library.io) 'package:searching_for_pets/core/backend/photo_bytes_io.dart';

Future<Uint8List?> readPhotoBytes(String source) => readPhotoBytesImpl(source);
