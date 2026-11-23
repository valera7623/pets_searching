import 'dart:async';

import 'package:searching_for_pets/features/announcements/data/seed/sample_announcements.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/domain/repositories/announcement_repository.dart';

class MemoryAnnouncementRepository implements AnnouncementRepository {
  MemoryAnnouncementRepository([List<Announcement>? seed])
    : _items = List<Announcement>.of(seed ?? sampleAnnouncements());

  final List<Announcement> _items;
  final _updates = StreamController<List<Announcement>>.broadcast();

  List<Announcement> _sorted() {
    final copy = List<Announcement>.of(_items);
    copy.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return copy;
  }

  void _emit() {
    if (!_updates.isClosed) _updates.add(_sorted());
  }

  @override
  Stream<List<Announcement>> watchAll() async* {
    yield _sorted();
    yield* _updates.stream;
  }

  @override
  Future<Announcement?> findById(String id) async {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Future<void> save(Announcement announcement) async {
    final index = _items.indexWhere((item) => item.id == announcement.id);
    if (index >= 0) {
      _items[index] = announcement;
    } else {
      _items.add(announcement);
    }
    _emit();
  }

  @override
  Future<void> updateStatus(String id, AnnouncementStatus status) async {
    final current = await findById(id);
    if (current == null) return;
    await save(current.copyWith(status: status));
  }

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((item) => item.id == id);
    _emit();
  }

  @override
  Future<void> dispose() async {
    await _updates.close();
  }
}
