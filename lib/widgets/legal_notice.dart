import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../l10n/l10n.dart';

/// Aviso legal (el mismo del README).
List<String> legalPoints(AppLocalizations t) => [
      t.legalPoint1,
      t.legalPoint2,
      t.legalPoint3,
      t.legalPoint4,
      t.legalPoint5,
    ];

class LegalNotice extends StatelessWidget {
  const LegalNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final p in legalPoints(context.l10n))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 7, right: 10),
                  child: CircleAvatar(radius: 3, backgroundColor: AppColors.accent),
                ),
                Expanded(child: Text(p, style: const TextStyle(color: AppColors.textDim, height: 1.4))),
              ],
            ),
          ),
      ],
    );
  }
}

/// Se muestra una sola vez, la primera vez que se abre la app.
Future<void> showLegalDialog(BuildContext context, VoidCallback onAccept) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      // Se desplaza si no cabe (letra grande, celular acostado).
      scrollable: true,
      backgroundColor: AppColors.surface2,
      title: Text(ctx.l10n.legalTitle),
      content: const LegalNotice(),
      actions: [
        FilledButton(
          onPressed: () {
            onAccept();
            Navigator.pop(ctx);
          },
          child: Text(ctx.l10n.legalAccept),
        ),
      ],
    ),
  );
}
