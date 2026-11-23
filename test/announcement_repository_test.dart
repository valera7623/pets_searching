import 'package:flutter_test/flutter_test.dart';
import 'package:searching_for_pets/features/announcements/data/local/memory_announcement_repository.dart';
import 'package:searching_for_pets/features/announcements/data/seed/sample_announcements.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/domain/feed_query.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/geo_point.dart';
import 'package:searching_for_pets/features/auth/data/local_auth_repository.dart';
import 'package:searching_for_pets/features/auth/domain/entities/user_profile.dart';
import 'package:searching_for_pets/features/create_announcement/domain/announcement_draft.dart';

void main() {
  test('фильтр оставляет только выбранный тип', () {
    final items = sampleAnnouncements();
    final lost = applyTypeFilter(items, AnnouncementType.lost);
    expect(lost, isNotEmpty);
    expect(lost.every((item) => item.type == AnnouncementType.lost), isTrue);
    expect(applyTypeFilter(items, null), items);
  });

  test('поиск и фильтр ленты сужают список и не ломают порядок', () {
    final items = sampleAnnouncements();
    final arbat = applyFeedQuery(items, const FeedQuery(text: '  Арбат '));
    expect(arbat.map((item) => item.id), ['seed-husky', 'seed-spitz']);

    final dogs = applyFeedQuery(
      items,
      const FeedQuery(text: 'арбат', species: AnimalSpecies.dog),
    );
    expect(dogs.map((item) => item.id), ['seed-husky', 'seed-spitz']);

    final cats = applyFeedQuery(
      items,
      const FeedQuery(type: AnnouncementType.lost, species: AnimalSpecies.cat),
    );
    expect(cats, isNotEmpty);
    expect(
      cats.every(
        (item) =>
            item.type == AnnouncementType.lost &&
            item.animal.species == AnimalSpecies.cat,
      ),
      isTrue,
    );
    expect(applyFeedQuery(items, const FeedQuery(text: '   ')), items);
  });

  test('черновик без фото и точки не проходит проверку', () {
    const draft = AnnouncementDraft(
      type: AnnouncementType.lost,
      species: AnimalSpecies.dog,
      breed: '',
      color: '',
      features: '',
      description: 'коротко',
      phone: '123',
      district: '',
      location: null,
      photoUrls: [],
    );
    expect(draft.validate(), 'Добавьте хотя бы одно фото');
  });

  test('готовый черновик становится объявлением', () {
    const draft = AnnouncementDraft(
      type: AnnouncementType.found,
      species: AnimalSpecies.cat,
      breed: 'Сиамская',
      color: 'Кремовый',
      features: 'Голубые глаза',
      description: 'Сидела у подъезда весь вечер и мяукала.',
      phone: '+7 903 000-00-00',
      district: 'Арбат',
      location: GeoPoint(latitude: 55.75, longitude: 37.59),
      photoUrls: ['memory://photo'],
    );
    expect(draft.validate(), isNull);
    final announcement = draft.toAnnouncement(
      id: 'local-1',
      author: demoUser,
      createdAt: DateTime.utc(2026, 11, 19),
    );
    expect(announcement.authorName, demoUser.name);
    expect(announcement.location.district, 'Арбат');
    expect(announcement.title, 'Нашлось: Сиамская');
  });

  test(
    'локальный репозиторий сохраняет объявление и отдаёт его в ленту',
    () async {
      final repository = MemoryAnnouncementRepository(sampleAnnouncements());
      final created = sampleAnnouncements().first.copyWith(id: 'created-1');
      await repository.save(created);
      final all = await repository.watchAll().first;
      expect(all.any((item) => item.id == 'created-1'), isTrue);
      await repository.dispose();
    },
  );

  test('автор может отметить объявление как нашлось', () async {
    final repository = MemoryAnnouncementRepository(sampleAnnouncements());
    await repository.updateStatus('seed-husky', AnnouncementStatus.resolved);
    final item = await repository.findById('seed-husky');
    expect(item?.status, AnnouncementStatus.resolved);
    await repository.dispose();
  });

  test('без Firebase приложение не входит демо-пользователем', () {
    expect(LocalAuthRepository().currentUser, isNull);
    expect(LocalAuthRepository.demo().currentUser?.id, demoUser.id);
  });
}
