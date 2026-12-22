import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../l10n/l10n.dart';

/// "Preparando audio… 8 s": muestra que la app está trabajando, no colgada.
/// Con [updatingEngine]: "Actualizando motor de YouTube…" (se actualiza yt-dlp para reintentar).
class PreparingLabel extends StatefulWidget {
  const PreparingLabel({
    super.key,
    required this.since,
    this.fontSize = 13,
    this.center = false,
    this.updatingEngine = false,
  });

  final DateTime since;
  final double fontSize;
  final bool center;
  final bool updatingEngine;

  @override
  State<PreparingLabel> createState() => _PreparingLabelState();
}

class _PreparingLabelState extends State<PreparingLabel> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = DateTime.now().difference(widget.since).inSeconds;
    return Text(
      widget.updatingEngine ? context.l10n.trackUpdatingEngine : context.l10n.trackPreparingAudio(s),
      maxLines: 1,
      textAlign: widget.center ? TextAlign.center : TextAlign.start,
      style: TextStyle(color: AppColors.accent, fontSize: widget.fontSize, fontWeight: FontWeight.w500),
    );
  }
}
