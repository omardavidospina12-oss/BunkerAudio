package com.drmusic.free

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Ajustes del sistema para que la música no se corte en segundo plano,
 * con atajos específicos para Xiaomi / HyperOS (batería e inicio automático).
 */
class SystemBridge(private val activity: Activity, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {

    private val pkg = activity.packageName

    init {
        MethodChannel(messenger, "drmusic/system").setMethodCallHandler(this)
    }

    private val isXiaomi: Boolean
        get() = listOf(Build.MANUFACTURER, Build.BRAND).any {
            it.lowercase().let { s -> "xiaomi" in s || "redmi" in s || "poco" in s }
        }

    private fun ignoringBatteryOptimizations(): Boolean {
        val pm = activity.getSystemService(PowerManager::class.java)
        return pm.isIgnoringBatteryOptimizations(pkg)
    }

    /** Intenta abrir cada intent en orden; devuelve el nombre del que funcionó. */
    private fun tryStart(vararg intents: Pair<String, Intent>): String? {
        for ((name, intent) in intents) {
            try {
                activity.startActivity(intent)
                return name
            } catch (_: ActivityNotFoundException) {
            } catch (_: SecurityException) {
            }
        }
        return null
    }

    private fun appDetails() =
        "detalles" to Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$pkg"))

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "info" -> result.success(
                mapOf(
                    "manufacturer" to Build.MANUFACTURER,
                    "model" to Build.MODEL,
                    "sdk" to Build.VERSION.SDK_INT,
                    "isXiaomi" to isXiaomi,
                    "ignoringBatteryOptimizations" to ignoringBatteryOptimizations(),
                )
            )
            // Diálogo estándar de Android "¿Permitir que se ejecute siempre en segundo plano?".
            // En HyperOS deja la batería de la app en "Sin restricciones".
            "requestIgnoreBatteryOptimizations" -> result.success(
                tryStart(
                    "dialogo" to Intent(
                        Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                        Uri.parse("package:$pkg")
                    ),
                    appDetails(),
                )
            )
            // Pantalla de ahorro de batería de la app en HyperOS/MIUI.
            "openAppBatterySettings" -> result.success(
                tryStart(
                    "xiaomi_bateria" to Intent().apply {
                        component = ComponentName(
                            "com.miui.powerkeeper",
                            "com.miui.powerkeeper.ui.HiddenAppsConfigActivity"
                        )
                        putExtra("package_name", pkg)
                        putExtra("package_label", "BunkerAudio")
                    },
                    appDetails(),
                )
            )
            // Inicio automático (solo existe en Xiaomi).
            "openAutostart" -> result.success(
                tryStart(
                    "xiaomi_autostart" to Intent().apply {
                        component = ComponentName(
                            "com.miui.securitycenter",
                            "com.miui.permcenter.autostart.AutoStartManagementActivity"
                        )
                    },
                    appDetails(),
                )
            )
            "openNotificationSettings" -> result.success(
                tryStart(
                    "notificaciones" to Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                        .putExtra(Settings.EXTRA_APP_PACKAGE, pkg),
                    appDetails(),
                )
            )
            "openAppDetails" -> result.success(tryStart(appDetails()))
            // Pantalla siempre encendida (karaoke).
            "keepScreenOn" -> {
                val on = call.argument<Boolean>("on") == true
                activity.runOnUiThread {
                    val flag = android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                    if (on) activity.window.addFlags(flag) else activity.window.clearFlags(flag)
                }
                result.success(null)
            }
            // Nombres de países en español (Radio Browser los da en inglés).
            "countryNames" -> {
                val lang = java.util.Locale(call.argument<String>("lang") ?: "es")
                val codes = call.argument<List<String>>("codes") ?: emptyList()
                result.success(codes.associateWith { java.util.Locale("", it).getDisplayCountry(lang) })
            }
            // Versión instalada (la de pubspec.yaml): para avisar de actualizaciones.
            "appVersion" -> result.success(
                activity.packageManager.getPackageInfo(pkg, 0).versionName
            )
            else -> result.notImplemented()
        }
    }
}
