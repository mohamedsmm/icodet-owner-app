import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../api/call_bridge_api.dart';
import '../../../core/l10n.dart';
import '../../../core/native/call_bridge.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';

/// The bridge's own state: whether the role is held and what is waiting to be
/// sent. Nothing here invents a call: the list is what the phone logged.
class BridgeState {
  const BridgeState({
    required this.holdsRole,
    required this.queued,
    required this.calls,
    required this.loading,
  });

  final bool holdsRole;
  final int queued;
  final List<Map<String, dynamic>> calls;
  final bool loading;

  BridgeState copyWith({
    bool? holdsRole,
    int? queued,
    List<Map<String, dynamic>>? calls,
    bool? loading,
  }) =>
      BridgeState(
        holdsRole: holdsRole ?? this.holdsRole,
        queued: queued ?? this.queued,
        calls: calls ?? this.calls,
        loading: loading ?? this.loading,
      );
}

final bridgeControllerProvider =
    AsyncNotifierProvider<BridgeController, BridgeState>(BridgeController.new);

class BridgeController extends AsyncNotifier<BridgeState> {
  /// The channel handler is set once, so a rebuilt provider does not stack
  /// listeners on the platform side.
  static bool _listening = false;

  @override
  Future<BridgeState> build() async {
    if (!_listening) {
      _listening = true;
      CallBridge.listen(() async {
        // The role dialog was answered: read the state again so the screen
        // stops saying «مش مسؤول» after the owner granted it.
        await refresh();
      });
    }
    final holds = await CallBridge.holdsRole();
    final calls = await CallBridge.queue();
    return BridgeState(
      holdsRole: holds,
      queued: calls.length,
      calls: calls,
      loading: false,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    // Send what is queued first, then show what is left.
    try {
      await ref.read(bridgeFlushProvider.future);
    } on Object {
      // A failed send is not a failed screen: the queue stays as it is.
    }
    state = await AsyncValue.guard(build);
  }

  /// Opens the system role dialog. The state is re-read afterwards because the
  /// answer arrives outside the app.
  Future<void> requestRole() async {
    await CallBridge.requestRole();
    await refresh();
  }

  Future<void> clearQueue() async {
    await CallBridge.clearQueue();
    await refresh();
  }
}

/// `2026-12-14T13:41:00+02:00` → `13:41 · 14/12`, so a row stays one line.
String _when(Object? raw) {
  final at = DateTime.tryParse('${raw ?? ''}')?.toLocal();
  if (at == null) return '';
  final minute = at.minute.toString().padLeft(2, '0');
  return '${at.hour}:$minute · ${at.day}/${at.month}';
}

class CallBridgeScreen extends ConsumerWidget {
  const CallBridgeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.palette;
    final async = ref.watch(bridgeControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSizes.pagePadding, 6, AppSizes.pagePadding, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.go('/more'),
                    child: Container(
                      width: 38,
                      height: 38,
                      margin: const EdgeInsetsDirectional.only(end: 8),
                      decoration: BoxDecoration(
                        border: Border.all(color: p.line),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.arrow_forward,
                          size: 19,
                          color: p.t1,
                          textDirection: TextDirection.ltr),
                    ),
                  ),
                  Expanded(
                    child: Text('جسر المكالمات',
                        style: context.texts.headlineSmall),
                  ),
                ],
              ),
            ),
            Expanded(
              child: switch (async) {
                // Pull to read the state again: the role dialog is answered
                // outside the app, and this is the manual way back if the
                // platform answer never arrives.
                AsyncData(:final value) => RefreshIndicator(
                    onRefresh: () =>
                        ref.read(bridgeControllerProvider.notifier).refresh(),
                    child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                        AppSizes.pagePadding, 10, AppSizes.pagePadding, 24),
                    children: [
                      AppCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  value.holdsRole
                                      ? Icons.check_circle_rounded
                                      : Icons.error_outline_rounded,
                                  size: 20,
                                  color: value.holdsRole ? p.okText : p.warnText,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    value.holdsRole
                                        ? 'التطبيق مسؤول عن المكالمات على الجهاز ده.'
                                        : 'التطبيق مش مسؤول عن المكالمات لسه.',
                                    style: context.texts.titleMedium,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'عشان التطبيق يشوف رقم المتصل لازم تديله صلاحية «مسؤولية المكالمات» من شاشة النظام. '
                              'الصلاحية دي تطبيق واحد بس على الجهاز يقدر ياخدها، فلو فيه تطبيق caller ID متثبت هيتشال.',
                              style: context.texts.bodySmall,
                            ),
                            // A grey, disabled button under a green tick read as
                            // «something is wrong». With the role held there is
                            // nothing left to press, so the button is gone.
                            if (!value.holdsRole) ...[
                              const SizedBox(height: 12),
                              SizedBox(
                                height: AppSizes.heightButton,
                                child: FilledButton(
                                  onPressed: () => ref
                                      .read(bridgeControllerProvider.notifier)
                                      .requestRole(),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: p.brand,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: const Text('فعّل مسؤولية المكالمات'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      AppCard(
                        margin: const EdgeInsets.only(top: AppSizes.cardGap),
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text('المكالمات المتسجلة على الجهاز',
                                style: context.texts.titleMedium),
                            const SizedBox(height: 4),
                            Text(
                              value.queued == 0
                                  // A row leaves the queue only after the
                                  // server accepts it. Without the role nothing
                                  // is recorded at all, and saying «اتسجل» would
                                  // claim work that never happened.
                                  ? (value.holdsRole
                                      ? 'مفيش مكالمات في الطابور — كل اللي اتسجل اتبعت للسيرفر.'
                                      : 'مفيش مكالمات متسجلة: التطبيق مش بيشوف المكالمات غير لما تفتح الصلاحية فوق.')
                                  : '${value.queued} مكالمة في الطابور، الأحدث تحت.',
                              style: context.texts.bodySmall,
                            ),
                            const SizedBox(height: 10),
                            for (final call in value.calls.reversed.take(20))
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Row(
                                  children: [
                                    Icon(
                                      call['direction'] == 'out'
                                          ? Icons.call_made_rounded
                                          : Icons.call_received_rounded,
                                      size: 16,
                                      color: p.t2,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${call['number'] ?? '—'}',
                                            textDirection: TextDirection.ltr,
                                            style: context.texts.bodyMedium,
                                          ),
                                          Text(
                                            _when(call['started_at']),
                                            textDirection: TextDirection.ltr,
                                            style: context.texts.labelSmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (value.calls.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              OutlinedButton(
                                onPressed: () => ref
                                    .read(bridgeControllerProvider.notifier)
                                    .clearQueue(),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: p.line),
                                ),
                                child: const Text('مسح الطابور'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  ),
                AsyncError() => Center(
                    child: AppErrorCard(
                      title: 'تعذر قراءة حالة الجسر',
                      retryLabel: l10n.retry,
                      onRetry: () =>
                          ref.read(bridgeControllerProvider.notifier).refresh(),
                    ),
                  ),
                _ => const Padding(
                    padding: EdgeInsets.all(AppSizes.pagePadding),
                    child: SkeletonBox(height: 160),
                  ),
              },
            ),
          ],
        ),
      ),
    );
  }
}
