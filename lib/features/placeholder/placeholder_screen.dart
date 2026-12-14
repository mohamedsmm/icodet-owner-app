import 'package:material_ui/material_ui.dart';

import '../../core/l10n.dart';
import '../../core/ui/tokens.dart';
import '../../core/ui/widgets.dart';

/// A tab or route that is not built yet. Keeps navigation honest instead of
/// pretending the screen exists.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({
    super.key,
    required this.title,
    required this.icon,
    this.description,
    this.showBack = false,
  });

  final String title;
  final IconData icon;
  final String? description;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSizes.pagePadding, 6, AppSizes.pagePadding, 0),
              child: Row(
                children: [
                  if (showBack)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).maybePop(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            border: Border.all(color: p.line),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child:
                              Icon(Icons.arrow_forward, size: 19, color: p.t1, textDirection: TextDirection.ltr),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Text(title, style: context.texts.headlineSmall),
                  ),
                  AppChip(label: l10n.comingSoon, background: p.soft),
                ],
              ),
            ),
            Expanded(
              child: EmptyState(
                icon: icon,
                title: title,
                subtitle: description ?? l10n.comingSoon,
                color: p.t2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
