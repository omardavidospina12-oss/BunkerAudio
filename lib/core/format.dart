import '../l10n/l10n.dart';

/// Formato de tiempos y saludos (igual que lib/format.js del escritorio).
String formatDuration(Duration? d) {
  if (d == null) return '--:--';
  final h = d.inHours;
  final m = d.inMinutes % 60;
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
}

/// "Buenos días" 5:00–11:59, "Buenas tardes" 12:00–18:29, "Buenas noches" 18:30–4:59.
String greeting([DateTime? now]) {
  final t = now ?? DateTime.now();
  final minutes = t.hour * 60 + t.minute;
  if (minutes >= 5 * 60 && minutes < 12 * 60) return l10n.fmtGoodMorning;
  if (minutes >= 12 * 60 && minutes < 18 * 60 + 30) return l10n.fmtGoodAfternoon;
  return l10n.fmtGoodEvening;
}
