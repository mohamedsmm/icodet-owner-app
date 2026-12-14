import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/client.dart';
import 'auth/auth_controller.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/api/owner_api.dart';
import 'cache/offline_cache.dart';

/// Overridden in main() once Hive is open.
final offlineCacheProvider = Provider<OfflineCache>(
  (ref) => throw UnimplementedError('offlineCacheProvider must be overridden'),
);

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final sessionStoreProvider = Provider<SessionStore>((ref) => SessionStore());

final authControllerProvider =
    AsyncNotifierProvider<AuthController, Session?>(AuthController.new);

/// The signed-in session, or null. Handy for widgets.
final sessionProvider = Provider<Session?>(
  (ref) => ref.watch(authControllerProvider).value,
);

final ownerApiProvider = Provider<OwnerApi>(
  (ref) => OwnerApi(ref.watch(apiClientProvider), ref.watch(sessionProvider)),
);

/// One branch filter shared by اليوم and التقارير. Null means all branches.
class SelectedBranch extends Notifier<int?> {
  static const _cacheKey = 'selected_branch';

  @override
  int? build() {
    final cached = ref.read(offlineCacheProvider).read(_cacheKey);
    final value = cached?.json['branch_id'];
    return value is num ? value.toInt() : null;
  }

  Future<void> select(int? branchId) async {
    state = branchId;
    await ref
        .read(offlineCacheProvider)
        .write(_cacheKey, {'branch_id': branchId}, DateTime.now());
  }
}

final selectedBranchProvider =
    NotifierProvider<SelectedBranch, int?>(SelectedBranch.new);
