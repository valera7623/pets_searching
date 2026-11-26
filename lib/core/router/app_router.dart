import 'package:go_router/go_router.dart';
import 'package:searching_for_pets/core/backend/auth_gate.dart';
import 'package:searching_for_pets/core/backend/app_backend.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/geo_point.dart';
import 'package:searching_for_pets/features/announcements/presentation/screens/announcement_detail_screen.dart';
import 'package:searching_for_pets/features/announcements/presentation/screens/feed_screen.dart';
import 'package:searching_for_pets/features/auth/presentation/screens/auth_screen.dart';
import 'package:searching_for_pets/features/chat/presentation/screens/chat_list_screen.dart';
import 'package:searching_for_pets/features/chat/presentation/screens/chat_thread_screen.dart';
import 'package:searching_for_pets/features/create_announcement/presentation/screens/create_announcement_screen.dart';
import 'package:searching_for_pets/features/create_announcement/presentation/screens/pick_location_screen.dart';
import 'package:searching_for_pets/features/map/presentation/screens/map_screen.dart';
import 'package:searching_for_pets/features/profile/presentation/screens/data_policy_screen.dart';
import 'package:searching_for_pets/features/profile/presentation/screens/profile_screen.dart';
import 'package:searching_for_pets/shared/shell/main_shell.dart';

final appRouter = _createRouter();

GoRouter _createRouter() {
  GoRouter.optionURLReflectsImperativeAPIs = true;
  return GoRouter(
    initialLocation: '/map',
    refreshListenable: authGate,
    redirect: (context, state) {
      if (!AppBackend.isReady) return null;
      final loggedIn = authGate.user != null;
      final path = state.matchedLocation;
      final isPublic = path == '/auth' || path == '/data-policy';
      if (!loggedIn && !isPublic) return '/auth';
      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/map',
                builder: (context, state) => const MapScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/feed',
                builder: (context, state) => const FeedScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/create',
                builder: (context, state) => const CreateAnnouncementScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/chats',
                builder: (context, state) => const ChatListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/announcements/:id',
        builder: (context, state) {
          return AnnouncementDetailScreen(id: state.pathParameters['id']!);
        },
      ),
      GoRoute(
        path: '/create/location',
        builder: (context, state) {
          final initial = state.extra;
          return PickLocationScreen(
            initial: initial is GeoPoint ? initial : null,
          );
        },
      ),
      GoRoute(path: '/auth', builder: (context, state) => const AuthScreen()),
      GoRoute(
        path: '/data-policy',
        builder: (context, state) => const DataPolicyScreen(),
      ),
      GoRoute(
        path: '/chats/:id',
        builder: (context, state) {
          final query = state.uri.queryParameters;
          final name = query['authorName'] ?? query['name'] ?? '';
          return ChatThreadScreen(
            announcementId: state.pathParameters['id']!,
            authorId: query['authorId'] ?? '',
            authorName: name,
            announcementTitle: query['title'] ?? '',
            participantId: query['participantId'] ?? '',
          );
        },
      ),
    ],
  );
}
