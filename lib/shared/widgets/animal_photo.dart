import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';
import 'package:searching_for_pets/shared/widgets/local_file_photo.dart';

class AnimalPhoto extends StatelessWidget {
  const AnimalPhoto({
    super.key,
    required this.source,
    this.species = AnimalSpecies.other,
    this.fit = BoxFit.cover,
  });

  final String? source;
  final AnimalSpecies species;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final path = source;
    if (path == null || path.isEmpty) return _placeholder();
    final bytes = _decodeDataUrl(path);
    if (bytes != null) {
      return Image.memory(bytes, fit: fit, gaplessPlayback: true);
    }
    if (path.startsWith('http') || path.startsWith('blob:')) {
      if (path.startsWith('http')) {
        return CachedNetworkImage(
          imageUrl: path,
          fit: fit,
          placeholder: (_, _) => _placeholder(),
          errorWidget: (_, _, _) => _placeholder(),
        );
      }
      return Image.network(
        path,
        fit: fit,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    return LocalFilePhoto(path: path, fit: fit, fallback: _placeholder());
  }

  Widget _placeholder() {
    return ColoredBox(
      color: const Color(0xFFE7E1D6),
      child: Center(
        child: Icon(switch (species) {
          AnimalSpecies.cat => Icons.cruelty_free,
          AnimalSpecies.bird => Icons.flutter_dash,
          AnimalSpecies.dog => Icons.pets,
          AnimalSpecies.other => Icons.pets,
        }, color: const Color(0xFF1F4D3A)),
      ),
    );
  }

  Uint8List? _decodeDataUrl(String value) {
    if (!value.startsWith('data:image')) return null;
    final comma = value.indexOf(',');
    if (comma < 0) return null;
    try {
      return base64Decode(value.substring(comma + 1));
    } on Object {
      return null;
    }
  }
}
