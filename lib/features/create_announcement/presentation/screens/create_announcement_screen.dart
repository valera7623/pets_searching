import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/core/backend/app_backend.dart';
import 'package:searching_for_pets/core/theme/app_colors.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/geo_point.dart';
import 'package:searching_for_pets/features/announcements/domain/services/breed_recognition_service.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/announcements_provider.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/feed_providers.dart';
import 'package:searching_for_pets/features/auth/presentation/providers/auth_providers.dart';
import 'package:searching_for_pets/features/create_announcement/domain/announcement_draft.dart';
import 'package:searching_for_pets/features/create_announcement/presentation/providers/create_announcement_providers.dart';
import 'package:searching_for_pets/features/map/presentation/providers/map_providers.dart';
import 'package:uuid/uuid.dart';

class _PickedPhoto {
  const _PickedPhoto({required this.bytes, required this.path});

  final Uint8List bytes;
  final String path;
}

class CreateAnnouncementScreen extends ConsumerStatefulWidget {
  const CreateAnnouncementScreen({super.key});

  @override
  ConsumerState<CreateAnnouncementScreen> createState() =>
      _CreateAnnouncementScreenState();
}

class _CreateAnnouncementScreenState
    extends ConsumerState<CreateAnnouncementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _breed = TextEditingController();
  final _color = TextEditingController();
  final _features = TextEditingController();
  final _description = TextEditingController();
  final _phone = TextEditingController();
  final _district = TextEditingController();
  final _picker = ImagePicker();

  AnnouncementType _type = AnnouncementType.lost;
  AnimalSpecies _species = AnimalSpecies.dog;
  final List<_PickedPhoto> _photos = [];
  GeoPoint? _location;
  bool _saving = false;
  bool _locating = false;
  bool _recognizing = false;
  bool _breedManual = false;
  BreedSuggestion? _suggestion;
  String? _recognitionNote;
  int _recognitionToken = 0;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    if (user?.phone != null) _phone.text = user!.phone!;
  }

  @override
  void dispose() {
    _breed.dispose();
    _color.dispose();
    _features.dispose();
    _description.dispose();
    _phone.dispose();
    _district.dispose();
    super.dispose();
  }

  Future<void> _addPhotos() async {
    final remaining = 5 - _photos.length;
    if (remaining <= 0) return;
    final files = await _picker.pickMultiImage(
      limit: remaining,
      imageQuality: 60,
      maxWidth: 1280,
    );
    if (files.isEmpty) return;
    final picked = <_PickedPhoto>[];
    for (final file in files.take(remaining)) {
      picked.add(
        _PickedPhoto(bytes: await file.readAsBytes(), path: file.path),
      );
    }
    if (!mounted) return;
    final firstPhoto = _photos.isEmpty;
    setState(() => _photos.addAll(picked));
    if (firstPhoto) await _recognize(picked.first.bytes);
  }

  Future<void> _recognize(Uint8List bytes) async {
    final token = ++_recognitionToken;
    setState(() {
      _recognizing = true;
      _suggestion = null;
      _recognitionNote = null;
      _breedManual = false;
    });
    try {
      final service = ref.read(breedRecognitionProvider);
      final suggestion = await service.recognize(bytes);
      if (!mounted || token != _recognitionToken) return;
      setState(() {
        _recognizing = false;
        _suggestion = suggestion;
        _recognitionNote = suggestion != null
            ? null
            : 'Не удалось определить породу. Можно ввести её вручную.';
      });
    } on Object {
      if (!mounted || token != _recognitionToken) return;
      setState(() {
        _recognizing = false;
        _recognitionNote =
            'Распознавание сейчас недоступно. Укажите породу вручную.';
      });
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    final point = await ref.read(deviceLocationProvider).current();
    if (!mounted) return;
    setState(() => _locating = false);
    if (point == null) {
      _showMessage('Не удалось получить геолокацию. Выберите точку на карте.');
      return;
    }
    setState(() => _location = point);
  }

  Future<void> _pickOnMap() async {
    final picked = await context.push<GeoPoint>(
      '/create/location',
      extra: _location,
    );
    if (!mounted || picked == null) return;
    setState(() => _location = picked);
  }

  Future<void> _submit() async {
    final user = ref.read(currentUserProvider);
    if (user == null) {
      _showMessage('Войдите, чтобы опубликовать объявление.');
      return;
    }
    final draft = AnnouncementDraft(
      type: _type,
      species: _species,
      breed: _breed.text,
      color: _color.text,
      features: _features.text,
      description: _description.text,
      phone: _phone.text,
      district: _district.text,
      location: _location,
      photoUrls: [for (final photo in _photos) _persistPhoto(photo)],
    );
    final error = draft.validate();
    if (error != null) {
      _showMessage(error);
      return;
    }
    setState(() => _saving = true);
    final announcement = draft.toAnnouncement(
      id: const Uuid().v4(),
      author: user,
    );
    await ref.read(announcementRepositoryProvider).save(announcement);
    if (!mounted) return;
    ref.read(selectedAnnouncementIdProvider.notifier).select(announcement.id);
    ref.read(feedQueryProvider.notifier).setType(null);
    setState(() => _saving = false);
    _showMessage(
      AppBackend.isReady
          ? 'Объявление опубликовано и появилось на карте.'
          : 'Объявление сохранено на устройстве. Сервер сейчас недоступен.',
    );
    context.go('/map');
  }

  String _persistPhoto(_PickedPhoto photo) {
    if (kIsWeb || photo.path.isEmpty) {
      return 'data:image/jpeg;base64,${base64Encode(photo.bytes)}';
    }
    return photo.path;
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    AppColors.bind(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Новое объявление')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            SegmentedButton<AnnouncementType>(
              segments: const [
                ButtonSegment(
                  value: AnnouncementType.lost,
                  label: Text('Потерялось'),
                  icon: Icon(Icons.search),
                ),
                ButtonSegment(
                  value: AnnouncementType.found,
                  label: Text('Нашлось'),
                  icon: Icon(Icons.volunteer_activism),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (value) =>
                  setState(() => _type = value.first),
            ),
            const SizedBox(height: 18),
            _SectionTitle(title: 'Фото', caption: '${_photos.length} из 5'),
            const SizedBox(height: 8),
            SizedBox(
              height: 92,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (var i = 0; i < _photos.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.memory(
                              _photos[i].bytes,
                              width: 92,
                              height: 92,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: IconButton(
                              tooltip: 'Удалить фото',
                              onPressed: () =>
                                  setState(() => _photos.removeAt(i)),
                              icon: const Icon(
                                Icons.cancel,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_photos.length < 5)
                    InkWell(
                      onTap: _addPhotos,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo_outlined,
                              color: AppColors.moss,
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Добавить',
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            if (_recognizing)
              const Row(
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 10),
                  Expanded(child: Text('Определяем породу…')),
                ],
              )
            else if (_suggestion != null && !_breedManual)
              _BreedSuggestionCard(
                suggestion: _suggestion!,
                onUse: () {
                  setState(() {
                    _breed.text = _suggestion!.breed;
                    final species = _suggestion!.species;
                    if (species != null) _species = species;
                    _breedManual = true;
                  });
                },
                onManual: () => setState(() => _breedManual = true),
              )
            else if (_recognitionNote != null)
              Text(
                _recognitionNote!,
                style: TextStyle(
                  color: AppColors.ink.withValues(alpha: 0.65),
                  fontSize: 13,
                ),
              ),
            if (_photos.isNotEmpty && !_recognizing)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => _recognize(_photos.first.bytes),
                  child: const Text('Распознать снова'),
                ),
              ),
            const SizedBox(height: 8),
            DropdownButtonFormField<AnimalSpecies>(
              initialValue: _species,
              decoration: const InputDecoration(labelText: 'Вид'),
              items: [
                for (final species in AnimalSpecies.values)
                  DropdownMenuItem(value: species, child: Text(species.title)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _species = value);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _breed,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Порода',
                hintText: 'Необязательно',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _color,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Окрас'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _features,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Особенности',
                hintText: 'Ошейник, кличка, шрам',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              minLines: 4,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Описание',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 18),
            const _SectionTitle(title: 'Где это было'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _district,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Район',
                hintText: 'Например, Хамовники',
              ),
            ),
            const SizedBox(height: 12),
            _LocationCard(
              location: _location,
              locating: _locating,
              onCurrent: _useCurrentLocation,
              onMap: _pickOnMap,
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Телефон для связи'),
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('save-announcement'),
              onPressed: _saving ? null : _submit,
              child: Text(_saving ? 'Публикуем…' : 'Опубликовать'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BreedSuggestionCard extends StatelessWidget {
  const _BreedSuggestionCard({
    required this.suggestion,
    required this.onUse,
    required this.onManual,
  });

  final BreedSuggestion suggestion;
  final VoidCallback onUse;
  final VoidCallback onManual;

  @override
  Widget build(BuildContext context) {
    final percent = (suggestion.confidence * 100).round();
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      decoration: BoxDecoration(
        color: AppColors.mossSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Похоже на: ${suggestion.breed} ($percent%)'),
          Row(
            children: [
              TextButton(onPressed: onUse, child: const Text('Использовать')),
              TextButton(
                onPressed: onManual,
                child: const Text('Ввести вручную'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.caption});

  final String title;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        const Spacer(),
        if (caption != null)
          Text(
            caption!,
            style: TextStyle(color: AppColors.ink.withValues(alpha: 0.55)),
          ),
      ],
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.location,
    required this.locating,
    required this.onCurrent,
    required this.onMap,
  });

  final GeoPoint? location;
  final bool locating;
  final VoidCallback onCurrent;
  final VoidCallback onMap;

  @override
  Widget build(BuildContext context) {
    final point = location;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            point == null
                ? 'Точка ещё не выбрана'
                : '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: locating ? null : onCurrent,
                  icon: locating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location),
                  label: const Text('Моё место'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onMap,
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('На карте'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
