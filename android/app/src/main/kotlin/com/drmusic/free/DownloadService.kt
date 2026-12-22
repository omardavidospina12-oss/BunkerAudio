package com.drmusic.free

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat

/**
 * Servicio en primer plano mientras hay descargas en la cola: así Android (y HyperOS)
 * no cierra la app a mitad de una descarga cuando queda en segundo plano.
 * Solo muestra la notificación de progreso; el trabajo lo hace yt-dlp desde YtDlpBridge.
 */
class DownloadService : Service() {

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val notification = build(this, intent?.getStringExtra(EXTRA_TEXT) ?: "Preparando…", intent?.getIntExtra(EXTRA_PROGRESS, -1) ?: -1)
        ServiceCompat.startForeground(
            this, NOTIFICATION_ID, notification,
            if (Build.VERSION.SDK_INT >= 29) ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC else 0
        )
        return START_NOT_STICKY
    }

    override fun onTimeout(startId: Int, fgsType: Int) {
        // Android 15 limita los servicios "dataSync"; si se agota el tiempo, se detiene.
        stopSelf()
    }

    companion object {
        private const val CHANNEL = "com.drmusic.free.downloads"
        private const val NOTIFICATION_ID = 7301
        private const val EXTRA_TEXT = "text"
        private const val EXTRA_PROGRESS = "progress"
        @Volatile private var running = false

        private fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT < 26) return
            val nm = context.getSystemService(NotificationManager::class.java)
            if (nm.getNotificationChannel(CHANNEL) == null) {
                nm.createNotificationChannel(
                    NotificationChannel(CHANNEL, "Descargas", NotificationManager.IMPORTANCE_LOW).apply {
                        description = "Progreso de las canciones que se están descargando"
                        setShowBadge(false)
                    }
                )
            }
        }

        private fun build(context: Context, text: String, progress: Int): Notification {
            ensureChannel(context)
            val open = context.packageManager.getLaunchIntentForPackage(context.packageName)
            val pi = PendingIntent.getActivity(context, 0, open, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            return NotificationCompat.Builder(context, CHANNEL)
                .setSmallIcon(R.drawable.ic_stat_download)
                .setContentTitle("Descargando música")
                .setContentText(text)
                .setOnlyAlertOnce(true)
                .setOngoing(true)
                .setSilent(true)
                .setContentIntent(pi)
                .setProgress(100, progress.coerceAtLeast(0), progress < 0)
                .build()
        }

        /** Muestra o actualiza la notificación (inicia el servicio la primera vez). */
        fun update(context: Context, text: String, progress: Int) {
            if (!running) {
                running = true
                val intent = Intent(context, DownloadService::class.java)
                    .putExtra(EXTRA_TEXT, text).putExtra(EXTRA_PROGRESS, progress)
                try {
                    androidx.core.content.ContextCompat.startForegroundService(context, intent)
                } catch (e: Exception) {
                    // Sin permiso para iniciarlo desde segundo plano: la descarga sigue igual.
                    running = false
                }
                return
            }
            context.getSystemService(NotificationManager::class.java)
                .notify(NOTIFICATION_ID, build(context, text, progress))
        }

        fun stop(context: Context) {
            if (!running) return
            running = false
            context.stopService(Intent(context, DownloadService::class.java))
        }
    }
}
