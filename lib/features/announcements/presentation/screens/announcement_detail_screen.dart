import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/core/theme/app_colors.dart';
import 'package:searching_for_pets/core/utils/formatters.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/announcements_provider.dart';
import 'package:searching_for_pets/features/auth/presentation/providers/auth_providers.dart';
import 'package:searching_for_pets/features/chat/presentation/chat_location.dart';
import 'package:searching_for_pets/features/map/presentation/widgets/announcement_map.dart';
import 'package:searching_for_pets/shared/widgets/animal_photo.dart';
import 'package:searching_for_pets/shared/widgets/announcement_type_badge.dart';
import 'package:url_launcher/url_launcher.dart';

class AnnouncementDetailScreen extends ConsumerWidget {
  const AnnouncementDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    AppColors.bind(context);
    final asyncItems = ref.watch(announcementsProvider);
    return asyncItems.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(body: Center(child: Text('$error'))),
      data: (items) {
        Announcement? announcement;
        for (final item in items) {
          if (item.id == id) announcement = item;
        }
        if (announcement == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Объявление не найдено')),
          );
        }
        final user = ref.watch(currentUserProvider);
        return _DetailBody(
          announcement: announcement,
          canResolve:
              user?.id == announcement.authorId &&
              announcement.status == AnnouncementStatus.active,
        );
      },
    );
  }
}

class _DetailBody extends ConsumerStatefulWidget {
  const _DetailBody({required this.announcement, required this.canResolve});

  final Announcement announcement;
  final bool canResolve;

  @override
  ConsumerState<_DetailBody> createState() => _DetailBodyState();
}

class _DetailBodyState extends ConsumerState<_DetailBody> {
  bool _resolving = false;

  Announcement get announcement => widget.announcement;

  Future<void> _call(BuildContext context) async {
    final digits = announcement.contactPhone.replaceAll(RegExp(r'[^\d+]'), '');
    final uri = Uri(scheme: 'tel', path: digits);
    final opened = await launchUrl(uri);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Позвоните: ${announcement.contactPhone}')),
      );
    }
  }

  Future<void> _markFound() async {
    setState(() => _resolving = true);
    await ref
        .read(announcementRepositoryProvider)
        .updateStatus(announcement.id, AnnouncementStatus.resolved);
    if (!mounted) return;
    setState(() => _resolving = false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Статус объявления: нашлось')));
  }

  @override
  Widget build(BuildContext context) {
    final animal = announcement.animal;
    return Scaffold(
      appBar: AppBar(title: Text(announcement.title)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          SizedBox(
            height: 280,
            child: PageView(
              children: [
                for (final photo in announcement.photoUrls)
                  AnimalPhoto(source: photo, species: animal.species),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AnnouncementTypeBadge(type: announcement.type),
                    const SizedBox(width: 8),
                    Text(announcement.status.title),
                    const Spacer(),
                    Text(formatAnnouncementDate(announcement.createdAt)),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  announcement.title,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(announcement.location.districtLabel),
                const SizedBox(height: 16),
                Text(
                  announcement.description,
                  style: const TextStyle(height: 1.4),
                ),
                const SizedBox(height: 16),
                _Fact(label: 'Вид', value: animal.species.title),
                if (animal.breed != null && animal.breed!.trim().isNotEmpty)
                  _Fact(label: 'Порода', value: animal.breed!),
                _Fact(label: 'Окрас', value: animal.color),
                if (animal.features != null &&
                    animal.features!.trim().isNotEmpty)
                  _Fact(label: 'Особенности', value: animal.features!),
                _Fact(label: 'Автор', value: announcement.authorName),
                _Fact(label: 'Телефон', value: announcement.contactPhone),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox(
                    height: 180,
                    child: AnnouncementMap(
                      announcements: [announcement],
                      selectedId: announcement.id,
                      onSelected: (_) {},
                      interactive: false,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => context.push(
                          chatLocation(
                            announcementId: announcement.id,
                            authorId: announcement.authorId,
                            authorName: announcement.authorName,
                            title: announcement.title,
                          ),
                        ),
                        icon: const Icon(Icons.chat_bubble_outline),
                        label: const Text('Написать'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _call(context),
                        icon: const Icon(Icons.call),
                        label: const Text('Позвонить'),
                      ),
                    ),
                  ],
                ),
                if (widget.canResolve) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _resolving ? null : _markFound,
                      child: Text(
                        _resolving ? 'Сохраняем…' : 'Отметить: нашлось',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(color: AppColors.ink.withValues(alpha: 0.55)),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
