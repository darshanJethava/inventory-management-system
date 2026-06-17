import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/repository_providers.dart';
import '../domain/entities/auth_user.dart';

class SessionNotifier extends Notifier<AuthUser?> {
  @override
  AuthUser? build() => null;

  void hydrate(AuthUser? user) {
    state = user;
  }

  Future<void> login({required String email, required String password}) async {
    final repo = ref.read(authRepositoryProvider);
    final payload = await repo.login(email: email, password: password);
    await repo.persistTokens(payload);
    state = payload.user;
  }

  Future<void> registerOwner({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String businessName,
    String? phone,
    String? businessType,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    final payload = await repo.registerOwner(
      email: email,
      password: password,
      firstName: firstName,
      lastName: lastName,
      businessName: businessName,
      phone: phone,
      businessType: businessType,
    );
    await repo.persistTokens(payload);
    state = payload.user;
  }

  Future<void> updateProfile({
    String? firstName,
    String? lastName,
    String? phone,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    final updated = await repo.updateProfile(
      firstName: firstName,
      lastName: lastName,
      phone: phone,
    );
    state = updated;
  }

  Future<void> logout() async {
    final repo = ref.read(authRepositoryProvider);
    await repo.logout();
    state = null;
  }
}

final sessionNotifierProvider =
    NotifierProvider<SessionNotifier, AuthUser?>(SessionNotifier.new);
