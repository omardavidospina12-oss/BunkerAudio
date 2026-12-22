package com.drmusic.free

import android.content.ContentUris
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.util.Size
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.Executors

/**
 * Música guardada en el celular (biblioteca de Android, MediaStore).
 *
 * - scan: lista las canciones (más de 30 s, marcadas como música). Las descargas de la
 *   app las quita LibraryRepository (solo las que tiene registradas).
 * - art: carátula incrustada en el archivo, guardada como JPG en la caché.
 */
class LocalMusicBridge(private val context: Context, messenger: BinaryMessenger) {
    private val pool = Executors.newFixedThreadPool(2)
    private val main = Handler(Looper.getMainLooper())
    private val artDir by lazy { File(context.cacheDir, "local_art").apply { mkdirs() } }

    init {
        MethodChannel(messenger, "drmusic/local").setMethodCallHandler { call, result ->
            when (call.method) {
                "scan" -> background(result) { scan() }
                "sdkInt" -> result.success(Build.VERSION.SDK_INT)
                "art" -> background(result) { art(call.argument<Number>("id")!!.toLong()) }
                else -> result.notImplemented()
            }
        }
    }

    private fun background(result: MethodChannel.Result, work: () -> Any?) {
        pool.execute {
            try {
                val value = work()
                main.post { result.success(value) }
            } catch (e: Exception) {
                main.post { result.error("local", e.message ?: e.toString(), null) }
            }
        }
    }

    private fun scan(): List<Map<String, Any?>> {
        val uri = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        val hasPath = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q
        val cols = mutableListOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.DATE_ADDED,
            MediaStore.Audio.Media.DISPLAY_NAME,
        )
        @Suppress("DEPRECATION")
        cols += if (hasPath) MediaStore.Audio.Media.RELATIVE_PATH else MediaStore.Audio.Media.DATA
        // Género de las etiquetas del archivo (Android lo da en la lista desde la versión 11).
        val hasGenre = Build.VERSION.SDK_INT >= Build.VERSION_CODES.R
        if (hasGenre) cols += MediaStore.Audio.Media.GENRE
        val out = mutableListOf<Map<String, Any?>>()
        context.contentResolver.query(
            uri, cols.toTypedArray(),
            "${MediaStore.Audio.Media.IS_MUSIC} != 0 AND ${MediaStore.Audio.Media.DURATION} >= 30000",
            null, "${MediaStore.Audio.Media.DATE_ADDED} DESC",
        )?.use { c ->
            while (c.moveToNext()) {
                val path = c.getString(7) ?: ""
                if (isPrivateAudio(path)) continue
                val id = c.getLong(0)
                out += mapOf(
                    "id" to id,
                    "uri" to ContentUris.withAppendedId(uri, id).toString(),
                    "title" to c.getString(1),
                    "artist" to c.getString(2),
                    "album" to c.getString(3),
                    "durationMs" to c.getLong(4),
                    "addedAt" to c.getLong(5) * 1000,
                    "fileName" to c.getString(6),
                    // Carpeta del archivo: RELATIVE_PATH es "Music/Album/"; DATA es la ruta completa.
                    "folder" to folderPath(path, hasPath).substringAfterLast('/'),
                    // Ruta completa de la carpeta (distingue dos carpetas con el mismo nombre).
                    "folderPath" to folderPath(path, hasPath),
                    "genre" to (if (hasGenre) c.getString(8) else null),
                )
            }
        }
        return out
    }

    private fun folderPath(path: String, hasPath: Boolean): String =
        if (hasPath) path.trimEnd('/') else path.substringBeforeLast('/')

    /**
     * Notas de voz y grabaciones: Android las marca a veces como "música" (p. ej. las de
     * WhatsApp). No son canciones y son privadas, así que no se muestran.
     */
    private fun isPrivateAudio(path: String): Boolean {
        val p = path.lowercase()
        return PRIVATE.any { p.contains(it) }
    }

    private companion object {
        val PRIVATE = listOf(
            "android/media/", "android/data/", "whatsapp", "telegram", "signal", "messenger",
            "recording", "recorder", "grabacion", "grabaciones", "voice note", "voicenote",
            "callrec", "call rec", "call_rec", "llamadas", "notifications/", "ringtones/", "alarms/",
        )
    }

    /** Ruta del JPG de la carátula, o null si el archivo no trae carátula. */
    private fun art(id: Long): String? {
        val file = File(artDir, "$id.jpg")
        val none = File(artDir, "$id.none")
        if (file.exists()) return file.absolutePath
        if (none.exists()) return null
        val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id)
        var bmp: Bitmap? = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            bmp = try {
                context.contentResolver.loadThumbnail(uri, Size(512, 512), null)
            } catch (_: Exception) {
                null
            }
        }
        if (bmp == null) {
            val r = MediaMetadataRetriever()
            try {
                r.setDataSource(context, uri)
                r.embeddedPicture?.let { bmp = BitmapFactory.decodeByteArray(it, 0, it.size) }
            } catch (_: Exception) {
            } finally {
                r.release()
            }
        }
        val b = bmp ?: run { none.createNewFile(); return null }
        FileOutputStream(file).use { b.compress(Bitmap.CompressFormat.JPEG, 88, it) }
        return file.absolutePath
    }
}
