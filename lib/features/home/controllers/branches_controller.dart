import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:owner/api/models/session.dart';
import 'package:owner/api/result.dart';
import 'package:owner/api/settings_api.dart';
import '../../../core/providers.dart';
import '../../../core/ui/tokens.dart';

/// The branches the account may switch between.
///
/// Login fills `session.branches` when `/pos/branches` answers, but a restored
/// session can hold none, and a failed call at sign-in was swallowed. The
/// picker therefore loads the list itself instead of trusting the session: an
/// account with a single branch still gets that branch, and «كل الفروع» stays
/// the first row.
class BranchesController extends AsyncNotifier<List<Branch>> {
  @override
  Future<List<Branch>> build() async {
    final session = await ref.watch(authControllerProvider.future);
    if (session == null) return const [];
    final fromSession = session.branches;
    final result = await ref.read(settingsApiProvider).branches();
    return switch (result) {
      ApiOk<List<Branch>>(:final value) when value.isNotEmpty => value,
      ApiOk<List<Branch>>() when fromSession.isNotEmpty => fromSession,
      // An empty answer is a real answer: the account has no branches to
      // switch between, and the sheet says so instead of failing silently.
      ApiOk<List<Branch>>() => const [],
      ApiFailure<List<Branch>>() => fromSession,
    };
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }
}

final branchesProvider =
    AsyncNotifierProvider<BranchesController, List<Branch>>(
  BranchesController.new,
);

/// The picker itself: «كل الفروع» first, then every branch, with a loading and
/// a failure state instead of a tap that does nothing.
///
/// Returns -1 for all branches, a branch id, or null when the owner backs out.
Future<int?> showBranchSheet({
  required BuildContext context,
  required WidgetRef ref,
  required int? selectedId,
  required String allLabel,
  required String title,
  required String cancelLabel,
}) {
  final p = context.palette;
  return showModalBottomSheet<int>(
    context: context,
    backgroundColor: p.raised,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
        child: Consumer(
          builder: (context, sheetRef, _) {
            final async = sheetRef.watch(branchesProvider);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: p.line,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(title, style: context.texts.titleMedium),
                const SizedBox(height: 6),
                ...switch (async) {
                  AsyncData(:final value) => _rows(
                      context,
                      sheetContext,
                      value,
                      selectedId,
                      allLabel,
                    ),
                  AsyncError(:final error) => [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Column(
                          children: [
                            Icon(Icons.cloud_off_rounded, size: 28, color: p.bad),
                            const SizedBox(height: 6),
                            Text('تعذر تحميل الفروع',
                                style: context.texts.titleSmall),
                            Text(
                              error is ApiMessage
                                  ? error.message
                                  : 'اتأكد من النت وجرب تاني.',
                              textAlign: TextAlign.center,
                              style: context.texts.bodySmall
                                  ?.copyWith(color: p.t2),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () => sheetRef
                                  .read(branchesProvider.notifier)
                                  .refresh(),
                              child: const Text('إعادة المحاولة'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  _ => [
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    ],
                },
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: Text(cancelLabel),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

List<Widget> _rows(
  BuildContext context,
  BuildContext sheetContext,
  List<Branch> branches,
  int? selectedId,
  String allLabel,
) {
  final p = context.palette;
  return [
    _BranchRow(
      label: allLabel,
      selected: selectedId == null,
      onTap: () => Navigator.of(sheetContext).pop(-1),
    ),
    for (final branch in branches)
      _BranchRow(
        label: branch.name,
        selected: selectedId == branch.id,
        onTap: () => Navigator.of(sheetContext).pop(branch.id),
      ),
    if (branches.isEmpty)
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Text(
          'مفيش فروع متاحة للحساب ده.',
          textAlign: TextAlign.center,
          style: context.texts.bodySmall?.copyWith(color: p.t2),
        ),
      ),
  ];
}

class _BranchRow extends StatelessWidget {
  const _BranchRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: context.texts.bodyLarge?.copyWith(
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? p.brandDark : p.t1,
                ),
              ),
            ),
            if (selected)
              Icon(Icons.check_rounded, size: 18, color: p.brandDark),
          ],
        ),
      ),
    );
  }
}

/// The name of the selected branch, resolved from the branch list the picker
/// loads, falling back to the copy that came with the session.
///
/// The screens used to read `session.branches` only, so a restored session
/// without branches showed «كل الفروع» even while a branch was selected.
final selectedBranchNameProvider = Provider<String?>((ref) {
  final id = ref.watch(selectedBranchProvider);
  if (id == null) return null;
  final loaded = ref.watch(branchesProvider).value;
  final fromSession = ref.watch(sessionProvider)?.branches;
  for (final branch in [...?loaded, ...?fromSession]) {
    if (branch.id == id) return branch.name;
  }
  return null;
});
