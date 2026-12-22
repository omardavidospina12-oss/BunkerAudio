import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/genres/genre_finder.dart';
import '../player/player_providers.dart';
import '../system/system_channel.dart';

/// Ajustes guardados en el celular.
class AppSettings {
  const AppSettings({
    required this.prefetchSearch,
    required this.legalAccepted,
    required this.autostartDone,
    required this.batteryPromptShown,
    required this.recentSearches,
    required this.lyricsEnabled,
    required this.autoplay,
    this.userName = '',
    this.welcomeDone = false,
    this.background = 'cover',
    this.onlineCovers = true,
    this.embedCovers = false,
    this.autoGenres = true,
    this.language = 'system',
  });

  /// Idioma: 'system' (el del celular, con español de respaldo), 'es', 'en' o 'pt'.
  final String language;

  /// Buscar en internet las carátulas que faltan en la música del celular.
  final bool onlineCovers;

  /// Guardar esas carátulas dentro de los archivos (con FFmpeg, pidiendo permiso).
  final bool embedCovers;

  /// Buscar el género de cada canción en internet (Deezer e iTunes).
  final bool autoGenres;

  /// Cómo quiere el usuario que lo saludemos ("Buenas noches, Dan"). Vacío = sin nombre.
  final String userName;

  /// Ya vio la bienvenida.
  final bool welcomeDone;

  /// Fondo de "Reproduciendo" (ver lib/core/backgrounds.dart).
  final String background;

  /// Precargar el primer resultado de cada búsqueda.
  final bool prefetchSearch;
  final bool legalAccepted;

  /// El usuario marcó que activó el inicio automático (Android no permite comprobarlo).
  final bool autostartDone;
  final bool batteryPromptShown;
  final List<String> recentSearches;

  /// Buscar letras en LRCLIB (las ya guardadas se ven aunque esté apagado).
  final bool lyricsEnabled;

  /// Al acabarse la cola, seguir con canciones parecidas a la última.
  final bool autoplay;

  AppSettings copyWith({
    bool? prefetchSearch,
    bool? legalAccepted,
    bool? autostartDone,
    bool? batteryPromptShown,
    List<String>? recentSearches,
    bool? lyricsEnabled,
    bool? autoplay,
    String? userName,
    bool? welcomeDone,
    String? background,
    bool? onlineCovers,
    bool? embedCovers,
    bool? autoGenres,
    String? language,
  }) =>
      AppSettings(
        prefetchSearch: prefetchSearch ?? this.prefetchSearch,
        legalAccepted: legalAccepted ?? this.legalAccepted,
        autostartDone: autostartDone ?? this.autostartDone,
        batteryPromptShown: batteryPromptShown ?? this.batteryPromptShown,
        recentSearches: recentSearches ?? this.recentSearches,
        lyricsEnabled: lyricsEnabled ?? this.lyricsEnabled,
        autoplay: autoplay ?? this.autoplay,
        userName: userName ?? this.userName,
        welcomeDone: welcomeDone ?? this.welcomeDone,
        background: background ?? this.background,
        onlineCovers: onlineCovers ?? this.onlineCovers,
        embedCovers: embedCovers ?? this.embedCovers,
        autoGenres: autoGenres ?? this.autoGenres,
        language: language ?? this.language,
      );
}

class AppSettingsNotifier extends Notifier<AppSettings> {
  static const _kPrefetch = 'settings.prefetchSearch';
  static const _kLegal = 'settings.legalAccepted';
  static const _kAutostart = 'settings.autostartDone';
  static const _kBatteryPrompt = 'settings.batteryPromptShown';
  static const _kRecent = 'search.recent';
  static const _kLyrics = 'settings.lyricsEnabled';
  static const kAutoplay = 'settings.autoplay';
  static const _kName = 'settings.userName';
  static const kWelcome = 'settings.welcomeDone';
  static const _kBackground = 'settings.background';
  static const _kOnlineCovers = 'settings.onlineCovers';
  static const _kEmbedCovers = 'settings.embedCovers';
  static const kAutoGenres = 'settings.autoGenres';
  static const _kLanguage = 'settings.language';

  @override
  AppSettings build() {
    final p = ref.watch(prefsProvider);
    return AppSettings(
      prefetchSearch: p.getBool(_kPrefetch) ?? true,
      legalAccepted: p.getBool(_kLegal) ?? false,
      autostartDone: p.getBool(_kAutostart) ?? false,
      batteryPromptShown: p.getBool(_kBatteryPrompt) ?? false,
      recentSearches: p.getStringList(_kRecent) ?? const [],
      lyricsEnabled: p.getBool(_kLyrics) ?? true,
      autoplay: p.getBool(kAutoplay) ?? true,
      userName: p.getString(_kName) ?? '',
      welcomeDone: p.getBool(kWelcome) ?? false,
      background: p.getString(_kBackground) ?? 'cover',
      onlineCovers: p.getBool(_kOnlineCovers) ?? true,
      embedCovers: p.getBool(_kEmbedCovers) ?? false,
      autoGenres: p.getBool(kAutoGenres) ?? true,
      language: p.getString(_kLanguage) ?? 'system',
    );
  }

  void setLanguage(String v) {
    ref.read(prefsProvider).setString(_kLanguage, v);
    state = state.copyWith(language: v);
  }

  void setOnlineCovers(bool v) {
    ref.read(prefsProvider).setBool(_kOnlineCovers, v);
    state = state.copyWith(onlineCovers: v);
  }

  void setAutoGenres(bool v) {
    ref.read(prefsProvider).setBool(kAutoGenres, v);
    state = state.copyWith(autoGenres: v);
    if (v) unawaited(genreFinder.run());
  }

  void setEmbedCovers(bool v) {
    ref.read(prefsProvider).setBool(_kEmbedCovers, v);
    state = state.copyWith(embedCovers: v);
  }

  void setUserName(String v) {
    final name = v.trim();
    ref.read(prefsProvider).setString(_kName, name);
    state = state.copyWith(userName: name);
  }

  void finishWelcome(String name) {
    setUserName(name);
    ref.read(prefsProvider).setBool(kWelcome, true);
    state = state.copyWith(welcomeDone: true);
  }

  void setBackground(String v) {
    ref.read(prefsProvider).setString(_kBackground, v);
    state = state.copyWith(background: v);
  }

  void setPrefetchSearch(bool v) {
    ref.read(prefsProvider).setBool(_kPrefetch, v);
    state = state.copyWith(prefetchSearch: v);
  }

  void setLyricsEnabled(bool v) {
    ref.read(prefsProvider).setBool(_kLyrics, v);
    state = state.copyWith(lyricsEnabled: v);
  }

  void setAutoplay(bool v) {
    ref.read(prefsProvider).setBool(kAutoplay, v);
    state = state.copyWith(autoplay: v);
  }

  void acceptLegal() {
    ref.read(prefsProvider).setBool(_kLegal, true);
    state = state.copyWith(legalAccepted: true);
  }

  void setAutostartDone(bool v) {
    ref.read(prefsProvider).setBool(_kAutostart, v);
    state = state.copyWith(autostartDone: v);
  }

  void markBatteryPromptShown() {
    ref.read(prefsProvider).setBool(_kBatteryPrompt, true);
    state = state.copyWith(batteryPromptShown: true);
  }

  void addRecentSearch(String q) {
    final list = [q, ...state.recentSearches.where((s) => s.toLowerCase() != q.toLowerCase())].take(10).toList();
    ref.read(prefsProvider).setStringList(_kRecent, list);
    state = state.copyWith(recentSearches: list);
  }

  void removeRecentSearch(String q) {
    final list = state.recentSearches.where((s) => s != q).toList();
    ref.read(prefsProvider).setStringList(_kRecent, list);
    state = state.copyWith(recentSearches: list);
  }
}

final appSettingsProvider = NotifierProvider<AppSettingsNotifier, AppSettings>(AppSettingsNotifier.new);

/// Estado de lo necesario para que la música no se corte en segundo plano.
class BackgroundStatus {
  const BackgroundStatus({required this.device, required this.notifications, required this.autostartDone});

  final DeviceInfo device;
  final bool notifications;
  final bool autostartDone;

  bool get batteryOk => device.ignoringBatteryOptimizations;

  /// Todo listo (en Xiaomi también cuenta el inicio automático).
  bool get allOk => notifications && batteryOk && (!device.isXiaomi || autostartDone);
}

/// Se recalcula con ref.invalidate al volver a la app desde los ajustes del sistema.
final backgroundStatusProvider = FutureProvider<BackgroundStatus>((ref) async {
  final autostart = ref.watch(appSettingsProvider.select((s) => s.autostartDone));
  final device = await SystemChannel.info();
  final notif = await Permission.notification.isGranted;
  return BackgroundStatus(device: device, notifications: notif, autostartDone: autostart);
});
