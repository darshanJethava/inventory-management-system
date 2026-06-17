import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/api_constants.dart';
import 'core/network/api_client.dart';
import 'core/storage/token_storage.dart';
import 'features/authentication/data/auth_repository.dart';
import 'features/authentication/presentation/session_notifier.dart';

Future<ProviderContainer> bootstrapContainer() async {
  WidgetsFlutterBinding.ensureInitialized();

  final container = ProviderContainer();

  // ── 1. Fire-and-forget warmup ping ────────────────────────────────────────
  // Calls /api/v1/health which (a) opens the MongoDB Atlas connection and
  // (b) compiles the Next.js route so the login request arrives to a warm
  // server. We do NOT await it — the app can open while the ping is in flight.
  _warmupBackend();

  // ── 2. Session restore ────────────────────────────────────────────────────
  try {
    // Dedicated startup client with 10 s fast-fail timeouts (not the 30/45 s
    // login client) so the app opens quickly even when the server is offline.
    final startupClient = ApiClient(tokenStorage: TokenStorage());
    final startupRepo = AuthRepository(
      dio: startupClient.startupDio,
      tokenStorage: TokenStorage(),
    );

    final restored = await startupRepo.restoreSession();
    container.read(sessionNotifierProvider.notifier).hydrate(restored?.user);
  } catch (_) {
    // Network/storage error during session restore → start unauthenticated.
    // The router will redirect to the login screen automatically.
    container.read(sessionNotifierProvider.notifier).hydrate(null);
  }

  return container;
}

/// Fire-and-forget: warms up the backend DB connection before the user
/// taps Login.  Runs concurrently with session restore.
void _warmupBackend() {
  final warmupDio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 15),
  ));

  warmupDio
      .get<dynamic>(ApiConstants.rest('/health'))
      .then((res) {
        if (kDebugMode) debugPrint('[warmup] backend ready: ${res.data}');
      })
      .catchError((Object e) {
        // Intentionally ignored — warmup is best-effort.
        if (kDebugMode) debugPrint('[warmup] backend not ready yet: $e');
      });
}
