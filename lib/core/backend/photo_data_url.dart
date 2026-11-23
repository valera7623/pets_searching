import 'dart:convert';
import 'dart:typed_data';

Uint8List? decodeDataUrl(String source) {
  if (!source.startsWith('data:')) return null;
  final comma = source.indexOf(',');
  if (comma < 0 || comma == source.length - 1) return null;
  try {
    return base64Decode(source.substring(comma + 1));
  } on FormatException {
    return null;
  }
}
