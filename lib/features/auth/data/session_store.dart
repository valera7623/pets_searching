import 'package:searching_for_pets/features/auth/data/session_store_stub.dart'
    if (dart.library.io) 'package:searching_for_pets/features/auth/data/session_store_io.dart';

Future<String?> readStoredSession() => readSession();

Future<void> writeStoredSession(String? value) => writeSession(value);
