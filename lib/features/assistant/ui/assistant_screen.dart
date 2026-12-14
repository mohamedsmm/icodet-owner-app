import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:owner/api/models/overview.dart';
import 'package:owner/core/ui/tokens.dart';
import 'package:owner/features/home/controllers/overview_controller.dart';

/// The owner's own numbers, asked for in words.
///
/// There is no model behind this screen and nothing is invented: every answer
/// is read from the overview the home screen already shows, and a fact the
/// server did not send is answered with «مش متاح» and the reason. An owner
/// deciding on a number must never be handed a made-up one.
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final List<_Exchange> _chat = [];

  static const _questions = <String>[
    'مبيعات النهاردة كام؟',
    'عدد الطلبات؟',
    'متوسط الفاتورة؟',
    'أفضل صنف؟',
    'مقارنة بامبارح؟',
    'مقارنة بيوم عادي؟',
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final async = ref.watch(overviewControllerProvider);
    final overview = async.value?.overview;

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
                    onTap: () => context.canPop() ? context.pop() : context.go('/today'),
                    child: Container(
                      width: 38,
                      height: 38,
                      margin: const EdgeInsetsDirectional.only(end: 8),
                      decoration: BoxDecoration(
                        border: Border.all(color: p.line),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.arrow_forward,
                          size: 19, color: p.t1, textDirection: TextDirection.ltr),
                    ),
                  ),
                  Icon(Icons.auto_awesome, size: 20, color: p.violet),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('المساعد الذكي',
                        style: context.texts.headlineSmall),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                    AppSizes.pagePadding, 12, AppSizes.pagePadding, 16),
                children: [
                  if (async.hasError)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Icon(Icons.cloud_off_rounded,
                              size: 16, color: context.palette.warnText),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'مقدرناش نجيب أرقامك دلوقتي. الردود تحت هتقول «مش متاح» لحد ما الاتصال يرجع.',
                              style: context.texts.bodySmall?.copyWith(
                                  color: context.palette.warnText),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_chat.isEmpty)
                    _Intro(onAsk: (question) => _ask(question, overview)),
                  for (final exchange in _chat) ...[
                    _Bubble(text: exchange.question, mine: true),
                    const SizedBox(height: 8),
                    _Bubble(text: exchange.answer, mine: false),
                    const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
            if (_chat.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final question in _questions)
                      _Chip(
                        label: question,
                        onTap: () => _ask(question, overview),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _ask(String question, Overview? overview) {
    final serverDown = ref.read(overviewControllerProvider).hasError;
    setState(() {
      _chat.add(
          _Exchange(question, answerFor(question, overview, serverDown: serverDown)));
    });
  }
}

class _Exchange {
  const _Exchange(this.question, this.answer);
  final String question;
  final String answer;
}

/// The one place a question becomes an answer. Pure and testable, and the only
/// producer of text this screen shows.
String answerFor(
  String question,
  Overview? overview, {
  bool serverDown = false,
}) {
  const missing = 'مش متاح';
  if (overview == null) {
    // «مفيش داتا» and «السيرفر مش راد» are different sentences: the first sends
    // the owner to his numbers, the second to the connection.
    return serverDown
        ? '$missing: مقدرناش نوصل لأرقامك دلوقتي (السيرفر مش راد). جرّب تاني بعد شوية.'
        : '$missing: الإحصائيات لسه ما وصلتش. اسحب الشاشة الرئيسية للتحديث.';
  }
  final q = question.trim();

  if (q.contains('مبيعات') || q.contains('مبيعات النهاردة')) {
    if (overview.sales.piastres <= 0) {
      return '$missing: مفيش مبيعات مسجلة النهاردة لحد دلوقتي.';
    }
    return 'مبيعات النهاردة ${overview.sales.formatted} ج.م لحد دلوقتي.';
  }
  if (q.contains('طلبات')) {
    if (overview.orders <= 0) return '$missing: مفيش طلبات اتسجلت النهاردة.';
    return 'عدد الطلبات النهاردة ${overview.orders} طلب.';
  }
  if (q.contains('متوسط')) {
    if (overview.orders <= 0) return '$missing: مفيش طلبات يحسب عليها المتوسط.';
    return 'متوسط الفاتورة ${overview.avgTicket.formatted} ج.م على ${overview.orders} طلب.';
  }
  if (q.contains('صنف') || q.contains('مبيعاً')) {
    return '$missing: قايمة الأصناف مبقتش تظهر على الرئيسية، افتح التقارير ← الأصناف.';
  }
  if (q.contains('امبارح') || q.contains('مقارنة بامبارح')) {
    final delta = overview.vsYesterdayPct;
    if (delta == null || delta == 0) {
      return '$missing: مفيش بيانات كافية لنفس الوقت من امبارح.';
    }
    final direction = delta > 0 ? 'أعلى' : 'أقل';
    return 'النهاردة $direction من نفس الوقت امبارح بـ${delta.abs().toStringAsFixed(0)}%.';
  }
  if (q.contains('امبارح') || q.contains('مقارنة بامبارح')) {
    final delta = overview.vsYesterdayPct;
    if (delta == null || delta == 0) {
      return '$missing: مفيش بيانات كافية لنفس الوقت من امبارح.';
    }
    final direction = delta > 0 ? 'أعلى' : 'أقل';
    return 'النهاردة $direction من نفس الوقت امبارح بـ${delta.abs().toStringAsFixed(0)}%.';
  }
  if (q.contains('عادي')) {
    final baseline = overview.sameWeekdayAvg?.piastres ?? 0;
    if (baseline <= 0) {
      return '$missing: مفيش متوسط 4 أسابيع لنفس اليوم لسه.';
    }
    final pct =
        (overview.sales.piastres / baseline * 100).clamp(0, 999).round();
    return 'النهاردة عند $pct% من يوم عادي زي النهاردة '
        '(${overview.sameWeekdayAvg!.formatted} ج.م).';
  }
  return '$missing: مش عارف أجاوب على السؤال ده من الأرقام اللي عندي. '
      'اسألني عن المبيعات، الطلبات، متوسط الفاتورة، المقارنة بامبارح، أو يوم عادي زي النهاردة.';
}

class _Intro extends StatelessWidget {
  const _Intro({required this.onAsk});

  final void Function(String question) onAsk;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.violetBg,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Icon(Icons.auto_awesome, size: 20, color: p.violet),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'اسألني عن أرقام مطعمك النهاردة. بجاوب من نفس الأرقام اللي في الشاشة، '
                  'ولو حاجة مش موجودة أقولك «مش متاح» مش أخمّنها.',
                  style: context.texts.bodySmall,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final question in _AssistantScreenState._questions)
              _Chip(label: question, onTap: () => onAsk(question)),
          ],
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: p.soft,
          border: Border.all(color: p.line),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(label, style: context.texts.labelSmall),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.text, required this.mine});

  final String text;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 300),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? p.brand : p.soft,
          border: mine ? null : Border.all(color: p.line),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          text,
          style: context.texts.bodySmall?.copyWith(
            color: mine ? Colors.white : p.t1,
          ),
        ),
      ),
    );
  }
}
