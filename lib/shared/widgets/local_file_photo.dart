import 'package:material_ui/material_ui.dart';

import 'local_file_photo_stub.dart'
    if (dart.library.io) 'local_file_photo_io.dart'
    as impl;

class LocalFilePhoto extends StatelessWidget {
  const LocalFilePhoto({
    super.key,
    required this.path,
    required this.fallback,
    this.fit = BoxFit.cover,
  });

  final String path;
  final BoxFit fit;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    return impl.localFilePhoto(path: path, fit: fit, fallback: fallback);
  }
}
