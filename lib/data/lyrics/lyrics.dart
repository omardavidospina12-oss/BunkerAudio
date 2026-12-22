/// Letras: modelo, formato LRC y qué línea toca en cada momento.
library;

/// Estado de la letra de una canción.
enum LyricsStatus {
  /// Con tiempos: se resalta la línea que suena.
  synced,

  /// Solo texto.
  plain,

  /// LRCLIB dice que no tiene letra.
  instrumental,

  /// No se encontró.
  none,

  /// Sin internet (no se guarda: se reintenta al volver la conexión).
  offline,

  /// LRCLIB no responde (tampoco se guarda).
  unavailable,

  /// La búsqueda de letras está apagada en Ajustes.
  disabled,
}

class LyricLine {
  const LyricLine(this.time, this.text);
  final Duration time;

  /// Vacío = hueco instrumental.
  final String text;
}

class Lyrics {
  const Lyrics(this.status, {this.lines = const [], this.plain = '', this.offset = Duration.zero});

  final LyricsStatus status;
  final List<LyricLine> lines;
  final String plain;

  /// Ajuste de sincronía elegido por el usuario para esta canción (positivo = la letra va antes).
  final Duration offset;

  bool get hasText => status == LyricsStatus.synced || status == LyricsStatus.plain;

  /// No se guarda: se vuelve a intentar.
  bool get transient => status == LyricsStatus.offline || status == LyricsStatus.unavailable;

  Lyrics withOffset(Duration o) => Lyrics(status, lines: lines, plain: plain, offset: o);
}

final _timestamp = RegExp(r'\[(\d{1,3}):(\d{1,2}(?:[.:]\d{1,3})?)\]');
final _offsetTag = RegExp(r'^\[offset:\s*([+-]?\d+)\s*\]', caseSensitive: false, multiLine: true);

/// "[01:02.50] hola" → LyricLine(62,5 s, "hola"), ordenadas. Admite varias marcas por línea.
List<LyricLine> parseLrc(String? text) {
  if (text == null || text.isEmpty) return const [];
  var offsetMs = 0;
  final m = _offsetTag.firstMatch(text);
  if (m != null) offsetMs = int.parse(m.group(1)!); // positivo: la letra va antes
  final lines = <LyricLine>[];
  for (final raw in text.split('\n')) {
    final stamps = _timestamp.allMatches(raw).toList();
    if (stamps.isEmpty) continue;
    final words = raw.replaceAll(_timestamp, '').trim();
    for (final s in stamps) {
      final secs = int.parse(s.group(1)!) * 60 + double.parse(s.group(2)!.replaceAll(':', '.'));
      final ms = (secs * 1000).round() - offsetMs;
      lines.add(LyricLine(Duration(milliseconds: ms < 0 ? 0 : ms), words));
    }
  }
  lines.sort((a, b) => a.time.compareTo(b.time));
  return lines;
}

/// La línea se resalta un poco antes de que suene: así se lee a tiempo.
const lyricsLead = Duration(milliseconds: 250);

/// Índice de la línea que suena en [t] (-1 antes de la primera). Búsqueda binaria.
int activeLineIndex(List<LyricLine> lines, Duration t) {
  if (lines.isEmpty) return -1;
  final at = t + lyricsLead;
  var lo = 0, hi = lines.length - 1, found = -1;
  while (lo <= hi) {
    final mid = (lo + hi) >> 1;
    if (lines[mid].time <= at) {
      found = mid;
      lo = mid + 1;
    } else {
      hi = mid - 1;
    }
  }
  return found;
}

/// Siguiente línea con texto después de [index] (los huecos instrumentales se saltan).
int nextTextLine(List<LyricLine> lines, int index) {
  for (var i = index + 1; i < lines.length; i++) {
    if (lines[i].text.isNotEmpty) return i;
  }
  return -1;
}
