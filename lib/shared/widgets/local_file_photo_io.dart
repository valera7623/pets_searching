import 'dart:io';

import 'package:material_ui/material_ui.dart';

Widget localFilePhoto({
  required String path,
  required BoxFit fit,
  required Widget fallback,
}) {
  return Image.file(File(path), fit: fit, errorBuilder: (_, _, _) => fallback);
}
