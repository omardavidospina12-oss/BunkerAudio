import 'package:flutter/services.dart';

/// Información y atajos del sistema (batería, inicio automático, notificaciones).
class DeviceInfo {
  const DeviceInfo({
    required this.manufacturer,
    required this.model,
    required this.sdk,
    required this.isXiaomi,
    required this.ignoringBatteryOptimizations,
  });

  final String manufacturer;
  final String model;
  final int sdk;
  final bool isXiaomi;
  final bool ignoringBatteryOptimizations;
}

class SystemChannel {
  static const _ch = MethodChannel('drmusic/system');

  static Future<DeviceInfo> info() async {
    final m = (await _ch.invokeMapMethod<String, dynamic>('info'))!;
    return DeviceInfo(
      manufacturer: m['manufacturer'] as String,
      model: m['model'] as String,
      sdk: m['sdk'] as int,
      isXiaomi: m['isXiaomi'] as bool,
      ignoringBatteryOptimizations: m['ignoringBatteryOptimizations'] as bool,
    );
  }

  static Future<String?> requestIgnoreBatteryOptimizations() =>
      _ch.invokeMethod<String>('requestIgnoreBatteryOptimizations');
  static Future<String?> openAppBatterySettings() => _ch.invokeMethod<String>('openAppBatterySettings');
  static Future<String?> openAutostart() => _ch.invokeMethod<String>('openAutostart');
  /// Nombres de los países (códigos ISO) en el idioma [lang], según Android.
  static Future<Map<String, String>> countryNames(List<String> codes, {String lang = 'es'}) async =>
      (await _ch.invokeMapMethod<String, String>('countryNames', {'codes': codes, 'lang': lang})) ?? const {};

  /// Versión instalada ("1.0.0").
  static Future<String> appVersion() async => (await _ch.invokeMethod<String>('appVersion')) ?? '0.0.0';

  /// Mantiene la pantalla encendida mientras se ve el karaoke.
  static Future<void> keepScreenOn(bool on) => _ch.invokeMethod<void>('keepScreenOn', {'on': on});

  static Future<String?> openNotificationSettings() => _ch.invokeMethod<String>('openNotificationSettings');
}
