/// Qué hacer con el video para que siga al audio.
class VideoCorrection {
  const VideoCorrection({this.seekTo, this.speed = 1});

  /// Saltar a esta posición (null: no hace falta).
  final Duration? seekTo;

  /// Velocidad del video (no tiene sonido: no se nota que cambie un poco).
  final double speed;
}

/// Desfase que ya no se corrige acelerando: se salta.
const _jump = Duration(milliseconds: 1500);

/// Al saltar en marcha, el video tarda un poco en arrancar: se apunta algo más adelante.
const _seekLead = Duration(milliseconds: 250);

/// Compara la posición del [video] con la del [audio] (el que manda). Los desfases pequeños se
/// corrigen con la velocidad (hasta ±15 %), sin saltos; los grandes, saltando.
VideoCorrection correctVideo({required Duration video, required Duration audio, required bool playing}) {
  final drift = (video - audio).inMilliseconds;
  if (!playing) return VideoCorrection(seekTo: drift.abs() > 300 ? audio : null);
  if (drift.abs() > _jump.inMilliseconds) return VideoCorrection(seekTo: audio + _seekLead);
  if (drift.abs() < 50) return const VideoCorrection();
  // Lo corrige en unos 3 segundos.
  return VideoCorrection(speed: (1 - drift / 3000).clamp(.85, 1.15).toDouble());
}
