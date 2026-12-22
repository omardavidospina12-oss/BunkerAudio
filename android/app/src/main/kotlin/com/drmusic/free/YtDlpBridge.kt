package com.drmusic.free

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.content.ContentValues
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import com.yausername.ffmpeg.FFmpeg
import com.yausername.youtubedl_android.YoutubeDL
import com.yausername.youtubedl_android.YoutubeDLRequest
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/**
 * Puente entre Flutter y yt-dlp (vía youtubedl-android).
 *
 * Usa yt-dlp tal como viene: solo arma la línea de comandos con opciones
 * documentadas de yt-dlp y devuelve su salida JSON a Dart.
 */
class YtDlpBridge(private val context: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {

    private val executor = Executors.newCachedThreadPool()
    private val main = Handler(Looper.getMainLooper())
    private val channel = MethodChannel(messenger, "drmusic/ytdlp")
    private val progressChannel = EventChannel(messenger, "drmusic/ytdlp/progress")
    private var progressSink: EventChannel.EventSink? = null

    /** Caché de yt-dlp (--cache-dir): guarda el reproductor de YouTube ya procesado. */
    private val cacheDir: File by lazy { File(context.cacheDir, "yt-dlp").apply { mkdirs() } }

    @Volatile private var initialized = false

    /**
     * Mantiene el procesador despierto mientras yt-dlp trabaja: con la pantalla
     * apagada, Android puede dormir la CPU a mitad de una búsqueda o resolución.
     */
    private val wakeLock: PowerManager.WakeLock by lazy {
        context.getSystemService(PowerManager::class.java)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "DRMusic:ytdlp")
            .apply { setReferenceCounted(true) }
    }

    init {
        channel.setMethodCallHandler(this)
        progressChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                progressSink = events
            }

            override fun onCancel(arguments: Any?) {
                progressSink = null
            }
        })
    }

    private fun ensureInit() {
        if (initialized) return
        synchronized(this) {
            if (!initialized) {
                YoutubeDL.getInstance().init(context.applicationContext)
                FFmpeg.getInstance().init(context.applicationContext)
                initialized = true
            }
        }
    }

    /** Formato de audio: M4A (AAC) si existe; si no, el mejor audio (Opus). */
    private val audioFormat = "bestaudio[ext=m4a]/bestaudio"

    private fun YoutubeDLRequest.common(call: MethodCall): YoutubeDLRequest {
        if (call.argument<Boolean>("cache") != false) addOption("--cache-dir", cacheDir.absolutePath)
        addOption("--no-warnings")
        call.argument<List<String>>("extra")?.let { extra ->
            var i = 0
            while (i < extra.size) {
                val name = extra[i]
                val value = extra.getOrNull(i + 1)
                if (value != null && !value.startsWith("--")) {
                    addOption(name, value); i += 2
                } else {
                    addOption(name); i += 1
                }
            }
        }
        return this
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        executor.execute {
            // Máximo 10 min por si yt-dlp se queda colgado.
            wakeLock.acquire(10 * 60 * 1000L)
            try {
                val value: Any? = when (call.method) {
                    "init", "version" -> {
                        ensureInit(); YoutubeDL.getInstance().versionName(context)
                    }
                    "search" -> {
                        ensureInit()
                        val query = call.argument<String>("query")!!
                        val limit = call.argument<Int>("limit") ?: 20
                        val req = YoutubeDLRequest("ytsearch$limit:$query").common(call)
                        req.addOption("--flat-playlist")
                        req.addOption("--dump-single-json")
                        YoutubeDL.getInstance().execute(req).out
                    }
                    "listing" -> {
                        // Lista plana (sin resolver cada video): búsquedas de YouTube y YouTube Music,
                        // Mix de una canción, álbumes, listas y canales. "items" = rango de yt-dlp (-I).
                        ensureInit()
                        val url = call.argument<String>("url")!!
                        val req = YoutubeDLRequest(url).common(call)
                        req.addOption("--flat-playlist")
                        req.addOption("--dump-single-json")
                        call.argument<String>("items")?.let { req.addOption("-I", it) }
                        YoutubeDL.getInstance().execute(req, call.argument<String>("processId")).out
                    }
                    "resolve" -> {
                        ensureInit()
                        val id = call.argument<String>("id")!!
                        val req = YoutubeDLRequest("https://www.youtube.com/watch?v=$id").common(call)
                        req.addOption("-f", audioFormat)
                        req.addOption("--dump-single-json")
                        req.addOption("--no-playlist")
                        YoutubeDL.getInstance().execute(req, "resolve_$id").out
                    }
                    "resolveVerbose" -> {
                        // Solo para medir: escribe en logcat cada línea de yt-dlp -v con su hora.
                        ensureInit()
                        val ids = call.argument<List<String>>("ids")!!
                        val id = ids.first()
                        val req = YoutubeDLRequest(ids.map { "https://www.youtube.com/watch?v=$it" }).common(call)
                        req.addOption("-f", audioFormat)
                        req.addOption("-v")
                        req.addOption("--simulate")
                        req.addOption("--no-playlist")
                        val t0 = System.currentTimeMillis()
                        val resp = YoutubeDL.getInstance().execute(req, "verbose_$id", true) { _, _, line ->
                            android.util.Log.i("DRVERBOSE", "+${System.currentTimeMillis() - t0} ms  $line")
                        }
                        android.util.Log.i("DRVERBOSE", "+${System.currentTimeMillis() - t0} ms  FIN (exit ${resp.exitCode})")
                        resp.out
                    }
                    "pythonStartup" -> {
                        // Solo para medir: cuánto tarda en arrancar Python + yt-dlp sin red.
                        ensureInit()
                        val req = YoutubeDLRequest(emptyList())
                        req.addOption("--version")
                        YoutubeDL.getInstance().execute(req).out.trim()
                    }
                    "download" -> download(call)
                    "deleteFile" -> deleteFile(call.argument<String>("uri")!!)
                    "fileExists" -> fileExists(call.argument<String>("uri")!!)
                    "downloadsNotify" -> {
                        DownloadService.update(context, call.argument<String>("text")!!, call.argument<Int>("progress") ?: -1)
                        null
                    }
                    "downloadsStop" -> {
                        DownloadService.stop(context); null
                    }
                    "update" -> {
                        ensureInit()
                        val status = YoutubeDL.getInstance()
                            .updateYoutubeDL(context, YoutubeDL.UpdateChannel.STABLE)
                        // Un yt-dlp nuevo puede traer otro procesamiento del reproductor.
                        cacheDir.deleteRecursively(); cacheDir.mkdirs()
                        mapOf(
                            "status" to (status?.name ?: "ERROR"),
                            "version" to YoutubeDL.getInstance().versionName(context)
                        )
                    }
                    "cancel" -> {
                        YoutubeDL.getInstance().destroyProcessById(call.argument<String>("processId")!!)
                    }
                    else -> {
                        main.post { result.notImplemented() }
                        return@execute
                    }
                }
                main.post { result.success(value) }
            } catch (e: Throwable) {
                // Traza completa en el registro (en release las clases van ofuscadas por R8:
                // se traducen con build/app/outputs/mapping/release/mapping.txt).
                android.util.Log.e("DRYTDLP", "${call.method} falló", e)
                main.post { result.error("YTDLP", e.message ?: e.toString(), null) }
            } finally {
                if (wakeLock.isHeld) wakeLock.release()
            }
        }
    }

    // ------------------------------------------------------------------ descargas

    /** Escapa texto para usarlo como reemplazo literal en --replace-in-metadata. */
    private fun literal(text: String) = text.replace("\\", "\\\\")

    /**
     * Descarga el audio con yt-dlp + FFmpeg y lo guarda en Música/BunkerAudio.
     *
     * - Formato: M4A (AAC) si existe; si no, Opus. Sin recodificar (-x solo cambia el contenedor:
     *   el M4A "DASH" de YouTube queda como M4A estándar que leen carros y reproductores viejos).
     * - Etiquetas: título y artista limpios (o los oficiales de YouTube Music si los hay) y
     *   la miniatura recortada en cuadrado como carátula.
     */
    private fun download(call: MethodCall): Map<String, Any?> {
        ensureInit()
        val id = call.argument<String>("id")!!
        val title = call.argument<String>("title")!!
        val artist = call.argument<String>("artist")!!
        val tmp = File(context.cacheDir, "dl/$id").apply { deleteRecursively(); mkdirs() }
        try {
            val req = YoutubeDLRequest("https://www.youtube.com/watch?v=$id").common(call)
            req.addOption("-f", audioFormat)
            req.addOption("--no-playlist")
            req.addOption("--no-mtime")
            req.addOption("-x")
            // --replace-in-metadata recibe 3 valores (campo, expresión, reemplazo): van como comandos.
            req.addCommands(
                listOf(
                    "--replace-in-metadata", "title", "(?s).+", literal(title),
                    "--replace-in-metadata", "uploader", "(?s).+", literal(artist),
                )
            )
            req.addOption("--embed-metadata")
            req.addOption("--embed-thumbnail")
            req.addOption("--convert-thumbnails", "jpg")
            req.addOption("--ppa", "ThumbnailsConvertor+FFmpeg_o:-c:v mjpeg -qmin 1 -qscale:v 2 -vf crop=ih:ih")
            req.addOption("-o", "${tmp.absolutePath}/%(id)s.%(ext)s")
            req.addOption("--print", "after_move:%(.{filepath,track,artist,album,ext})j")
            var lastSent = -1
            val resp = YoutubeDL.getInstance().execute(req, "dl_$id") { progress, eta, line ->
                val processing = line.startsWith("[ExtractAudio]") || line.startsWith("[FixupM4a]") ||
                    line.startsWith("[EmbedThumbnail]") || line.startsWith("[Metadata]") ||
                    line.startsWith("[ThumbnailsConvertor]")
                val p = progress.toInt()
                if (processing || p != lastSent) {
                    lastSent = p
                    main.post {
                        progressSink?.success(
                            mapOf(
                                "id" to id, "progress" to progress.toDouble(), "eta" to eta,
                                "stage" to if (processing) "processing" else "downloading"
                            )
                        )
                    }
                }
            }
            val json = org.json.JSONObject(resp.out.trim().lines().last { it.trim().startsWith("{") })
            val file = File(json.getString("filepath"))
            if (!file.exists()) throw IllegalStateException("yt-dlp no dejó el archivo")
            val ext = file.extension.lowercase()
            fun opt(k: String) = json.optString(k).takeIf { it.isNotBlank() && it != "null" && it != "NA" }
            val shownTitle = opt("track") ?: title
            val shownArtist = opt("artist") ?: artist
            val uri = saveToMusic(file, "$shownArtist - $shownTitle", ext)
            return mapOf(
                "uri" to uri,
                "size" to file.length(),
                "ext" to ext,
                "track" to opt("track"),
                "artist" to opt("artist"),
                "album" to opt("album"),
            )
        } finally {
            tmp.deleteRecursively()
        }
    }

    private fun safeName(name: String) =
        name.replace(Regex("[\\\\/:*?\"<>|\\p{Cntrl}]"), " ").replace(Regex("\\s+"), " ").trim().take(150)

    /** Copia el archivo a Música/BunkerAudio y devuelve su URI (content:// o file://). */
    private fun saveToMusic(file: File, baseName: String, ext: String): String {
        val name = "${safeName(baseName)}.$ext"
        val mime = when (ext) {
            "m4a" -> "audio/mp4"
            "opus", "ogg" -> "audio/ogg"
            else -> "audio/*"
        }
        if (Build.VERSION.SDK_INT >= 29) {
            val resolver = context.contentResolver
            val values = ContentValues().apply {
                put(MediaStore.Audio.Media.DISPLAY_NAME, name)
                put(MediaStore.Audio.Media.MIME_TYPE, mime)
                put(MediaStore.Audio.Media.RELATIVE_PATH, "${Environment.DIRECTORY_MUSIC}/BunkerAudio")
                put(MediaStore.Audio.Media.IS_PENDING, 1)
            }
            val collection = MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
            val uri = resolver.insert(collection, values)
                ?: throw IllegalStateException("No se pudo crear el archivo en Música")
            try {
                resolver.openOutputStream(uri)!!.use { out -> file.inputStream().use { it.copyTo(out) } }
                resolver.update(uri, ContentValues().apply { put(MediaStore.Audio.Media.IS_PENDING, 0) }, null, null)
            } catch (e: Exception) {
                resolver.delete(uri, null, null)
                throw e
            }
            return uri.toString()
        }
        @Suppress("DEPRECATION")
        var dir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_MUSIC), "BunkerAudio")
        if (!dir.mkdirs() && !dir.isDirectory) {
            dir = File(context.getExternalFilesDir(Environment.DIRECTORY_MUSIC), "BunkerAudio").apply { mkdirs() }
        }
        val target = File(dir, name)
        file.copyTo(target, overwrite = true)
        return Uri.fromFile(target).toString()
    }

    private fun deleteFile(uri: String): Boolean {
        val u = Uri.parse(uri)
        if (u.scheme == "file") return File(u.path!!).delete()
        return try {
            context.contentResolver.delete(u, null, null) > 0
        } catch (e: Exception) {
            false
        }
    }

    private fun fileExists(uri: String): Boolean {
        val u = Uri.parse(uri)
        if (u.scheme == "file") return File(u.path!!).exists()
        return try {
            context.contentResolver.openFileDescriptor(u, "r")?.use { true } ?: false
        } catch (e: Exception) {
            false
        }
    }
}
