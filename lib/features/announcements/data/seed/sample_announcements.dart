import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/geo_point.dart';

const _photo = 'https://images.unsplash.com';

List<Announcement> sampleAnnouncements() {
  return List<Announcement>.of(_seed);
}

final _seed = <Announcement>[
  Announcement(
    id: 'seed-husky',
    type: AnnouncementType.lost,
    status: AnnouncementStatus.active,
    animal: const AnimalDetails(
      species: AnimalSpecies.dog,
      breed: 'Сибирский хаски',
      color: 'Серо-белый',
      features: 'Голубые глаза, ошейник с красной биркой',
    ),
    description:
        'Убежал вечером с Арбата. Откликается на кличку Норд, людей не боится.',
    location: const GeoPoint(
      latitude: 55.7520,
      longitude: 37.5895,
      district: 'Арбат',
    ),
    contactPhone: '+7 903 111-22-33',
    authorId: 'user-maria',
    authorName: 'Мария Лебедева',
    photoUrls: const [
      '$_photo/photo-1605568427561-40dd23c2acea?auto=format&fit=crop&w=900&q=70',
    ],
    createdAt: DateTime.utc(2026, 11, 18, 16, 20),
  ),
  Announcement(
    id: 'seed-spitz',
    type: AnnouncementType.found,
    status: AnnouncementStatus.active,
    animal: const AnimalDetails(
      species: AnimalSpecies.dog,
      breed: 'Померанский шпиц',
      color: 'Рыжий',
      features: 'Маленький, без ошейника',
    ),
    description: 'Крутился у подъезда на Старом Арбате. Сейчас у меня дома, очень дружелюбный.',
    location: const GeoPoint(
      latitude: 55.7492,
      longitude: 37.5948,
      district: 'Арбат',
    ),
    contactPhone: '+7 926 444-10-18',
    authorId: 'user-igor',
    authorName: 'Игорь Панин',
    photoUrls: const [
      '$_photo/photo-1583511655826-05700d52f4d9?auto=format&fit=crop&w=900&q=70',
    ],
    createdAt: DateTime.utc(2026, 11, 19, 8, 5),
  ),
  Announcement(
    id: 'seed-white-cat',
    type: AnnouncementType.lost,
    status: AnnouncementStatus.active,
    animal: const AnimalDetails(
      species: AnimalSpecies.cat,
      breed: 'Домашняя',
      color: 'Белая',
      features: 'Розовый нос, пугливая',
    ),
    description: 'Выскочила из переноски у метро Тверская. На ошейнике телефон, но трубку не берёт.',
    location: const GeoPoint(
      latitude: 55.7648,
      longitude: 37.6062,
      district: 'Тверской',
    ),
    contactPhone: '+7 915 220-18-40',
    authorId: 'user-olga',
    authorName: 'Ольга Ким',
    photoUrls: const [
      '$_photo/photo-1514888286974-6c03e2ca1dba?auto=format&fit=crop&w=900&q=70',
    ],
    createdAt: DateTime.utc(2026, 11, 17, 19, 40),
  ),
  Announcement(
    id: 'seed-grey-cat',
    type: AnnouncementType.found,
    status: AnnouncementStatus.active,
    animal: const AnimalDetails(
      species: AnimalSpecies.cat,
      color: 'Дымчатый',
      features: 'Худой, трётся о ноги',
    ),
    description: 'Сидит во дворе на Тверском бульваре второй день. Покормил, ищет хозяина.',
    location: const GeoPoint(
      latitude: 55.7675,
      longitude: 37.6030,
      district: 'Тверской',
    ),
    contactPhone: '+7 909 555-61-20',
    authorId: 'user-pavel',
    authorName: 'Павел Орлов',
    photoUrls: const [
      '$_photo/photo-1511044568932-338cba0ad803?auto=format&fit=crop&w=900&q=70',
    ],
    createdAt: DateTime.utc(2026, 11, 18, 11, 15),
  ),
  Announcement(
    id: 'seed-orange-cat',
    type: AnnouncementType.found,
    status: AnnouncementStatus.active,
    animal: const AnimalDetails(
      species: AnimalSpecies.cat,
      color: 'Рыжий',
      features: 'Белые лапы, громко мяукает',
    ),
    description: 'Нашли в Хамовниках у парка. Кастрирован, похоже, домашний.',
    location: const GeoPoint(
      latitude: 55.7355,
      longitude: 37.5785,
      district: 'Хамовники',
    ),
    contactPhone: '+7 903 700-12-90',
    authorId: 'user-elena',
    authorName: 'Елена Фомина',
    photoUrls: const [
      '$_photo/photo-1574158622682-e40e69881006?auto=format&fit=crop&w=900&q=70',
    ],
    createdAt: DateTime.utc(2026, 11, 16, 14, 0),
  ),
  Announcement(
    id: 'seed-labrador',
    type: AnnouncementType.lost,
    status: AnnouncementStatus.active,
    animal: const AnimalDetails(
      species: AnimalSpecies.dog,
      breed: 'Лабрадор',
      color: 'Палевый',
      features: 'Шрам на левом ухе, кличка Берта',
    ),
    description:
        'Сорвалась с поводка в Сокольниках. Очень активная, может уйти далеко.',
    location: const GeoPoint(
      latitude: 55.7895,
      longitude: 37.6795,
      district: 'Сокольники',
    ),
    contactPhone: '+7 916 333-48-21',
    authorId: 'user-denis',
    authorName: 'Денис Волков',
    photoUrls: const [
      '$_photo/photo-1552053831-71594a27632d?auto=format&fit=crop&w=900&q=70',
    ],
    createdAt: DateTime.utc(2026, 11, 19, 6, 45),
  ),
  Announcement(
    id: 'seed-dachshund',
    type: AnnouncementType.lost,
    status: AnnouncementStatus.active,
    animal: const AnimalDetails(
      species: AnimalSpecies.dog,
      breed: 'Такса',
      color: 'Чёрно-подпалая',
      features: 'Короткий хвост, зелёный ошейник',
    ),
    description: 'Пропала утром возле метро Марьина Роща. Боится машин.',
    location: const GeoPoint(
      latitude: 55.7965,
      longitude: 37.6175,
      district: 'Марьина Роща',
    ),
    contactPhone: '+7 925 141-77-02',
    authorId: 'user-kira',
    authorName: 'Кира Мельник',
    photoUrls: const [
      '$_photo/photo-1612195583950-b8fd34c87093?auto=format&fit=crop&w=900&q=70',
    ],
    createdAt: DateTime.utc(2026, 11, 15, 9, 10),
  ),
  Announcement(
    id: 'seed-mixed',
    type: AnnouncementType.found,
    status: AnnouncementStatus.active,
    animal: const AnimalDetails(
      species: AnimalSpecies.dog,
      color: 'Рыже-белый',
      features: 'Средний размер, виляет хвостом',
    ),
    description: 'Бегал у Третьяковки без ошейника. Сейчас на передержке.',
    location: const GeoPoint(
      latitude: 55.7340,
      longitude: 37.6380,
      district: 'Замоскворечье',
    ),
    contactPhone: '+7 903 818-20-54',
    authorId: 'user-sergey',
    authorName: 'Сергей Ильин',
    photoUrls: const [
      '$_photo/photo-1587300003388-59208cc962cb?auto=format&fit=crop&w=900&q=70',
    ],
    createdAt: DateTime.utc(2026, 11, 14, 18, 30),
  ),
  Announcement(
    id: 'seed-british',
    type: AnnouncementType.lost,
    status: AnnouncementStatus.active,
    animal: const AnimalDetails(
      species: AnimalSpecies.cat,
      breed: 'Британская',
      color: 'Голубой',
      features: 'Круглая морда, чип есть',
    ),
    description:
        'Выпал из окна на Таганке. Кличка Базиль, на руки идёт не сразу.',
    location: const GeoPoint(
      latitude: 55.7405,
      longitude: 37.6545,
      district: 'Таганский',
    ),
    contactPhone: '+7 916 909-33-70',
    authorId: 'user-alina',
    authorName: 'Алина Громова',
    photoUrls: const [
      '$_photo/photo-1596854407944-bf87f6fdd49e?auto=format&fit=crop&w=900&q=70',
    ],
    createdAt: DateTime.utc(2026, 11, 13, 21, 5),
  ),
  Announcement(
    id: 'seed-parrot',
    type: AnnouncementType.lost,
    status: AnnouncementStatus.active,
    animal: const AnimalDetails(
      species: AnimalSpecies.bird,
      breed: 'Волнистый попугай',
      color: 'Зелёный',
      features: 'Жёлтая голова, говорит «привет»',
    ),
    description: 'Вылетел с балкона на Якиманке. Может сесть на подоконник.',
    location: const GeoPoint(
      latitude: 55.7372,
      longitude: 37.6118,
      district: 'Якиманка',
    ),
    contactPhone: '+7 926 010-44-86',
    authorId: 'user-timur',
    authorName: 'Тимур Сафин',
    photoUrls: const [
      '$_photo/photo-1552728089-57bdde30beb3?auto=format&fit=crop&w=900&q=70',
    ],
    createdAt: DateTime.utc(2026, 11, 12, 12, 25),
  ),
  Announcement(
    id: 'seed-presnya',
    type: AnnouncementType.found,
    status: AnnouncementStatus.resolved,
    animal: const AnimalDetails(
      species: AnimalSpecies.dog,
      breed: 'Корги',
      color: 'Рыжий с белым',
      features: 'Короткие лапы, синий поводок',
    ),
    description: 'Хозяин уже нашёлся. Объявление оставлено как пример закрытого статуса.',
    location: const GeoPoint(
      latitude: 55.7610,
      longitude: 37.5585,
      district: 'Пресненский',
    ),
    contactPhone: '+7 903 600-19-73',
    authorId: 'user-nina',
    authorName: 'Нина Ершова',
    photoUrls: const [
      '$_photo/photo-1517849845537-4d257902454a?auto=format&fit=crop&w=900&q=70',
    ],
    createdAt: DateTime.utc(2026, 11, 10, 15, 50),
  ),
  Announcement(
    id: 'seed-basmanny',
    type: AnnouncementType.lost,
    status: AnnouncementStatus.active,
    animal: const AnimalDetails(
      species: AnimalSpecies.cat,
      color: 'Трёхцветный',
      features: 'Колокольчик на ошейнике',
    ),
    description: 'Пропала ночью в Басманном. Обычно не отходит дальше двора.',
    location: const GeoPoint(
      latitude: 55.7668,
      longitude: 37.6580,
      district: 'Басманный',
    ),
    contactPhone: '+7 915 777-28-64',
    authorId: 'user-vera',
    authorName: 'Вера Щукина',
    photoUrls: const [
      '$_photo/photo-1495360010541-f48722b34f7d?auto=format&fit=crop&w=900&q=70',
    ],
    createdAt: DateTime.utc(2026, 11, 19, 4, 15),
  ),
];
