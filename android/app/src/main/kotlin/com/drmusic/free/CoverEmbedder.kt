package com.drmusic.free

import android.app.Activity
import android.content.Context
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.util.Log
import com.yausername.ffmpeg.FFmpeg
import java.io.File
import java.util.concurrent.TimeUnit

/**
 * Guarda carátulas dentro de los archivos de música del celular con FFmpeg, para que se
 * vean también en otros reproductores. Android pide permiso una vez para todo el lote
 * (MediaStore.createWriteRequest); si el usuario dice que no, no se toca nada.
 */
class CoverEmbedder(private val context: Context) {

    /** Petición de permiso para modificar [uris] (Android 11+), o null si no hace falta. */
    fun writeRequest(uris: List<Uri>): android.app.PendingIntent? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            MediaStore.createWriteRequest(context.contentResolver, uris)
        } else {
            null
        }

    /**
     * Incrusta cada carátula. Devuelve cuántas salieron bien y las que fallaron con su motivo.
     *
     * El archivo original nunca se pierde: antes de tocarlo se guarda una copia de respaldo, el
     * archivo nuevo se comprueba con FFmpeg, y después de escribirlo se verifica su tamaño. Si algo
     * falla, se restaura el original desde el respaldo. Si la app se cierra a mitad de la escritura,
     * la siguiente vez se restaura sola (ver [recoverPending]).
     */
    fun embed(items: List<Map<String, String>>): Map<String, Any> {
        FFmpeg.getInstance().init(context.applicationContext)
        val work = workDir()
        recoverPending(work)
        // Archivos a medio hacer de una vez que la app se cerró: solo ocupan espacio.
        work.listFiles { f -> f.name.startsWith("out_") }?.forEach { it.delete() }
        var ok = 0
        val failed = mutableListOf<Map<String, String>>()
        for (item in items) {
            val uri = Uri.parse(item["uri"]!!)
            try {
                embedOne(work, uri, File(item["cover"]!!), item)
                ok++
            } catch (e: Exception) {
                Log.w("DRCOVER", "no se pudo guardar en $uri: $e")
                failed += mapOf("uri" to uri.toString(), "error" to (e.message ?: e.toString()))
            }
        }
        return mapOf("ok" to ok, "failed" to failed)
    }

    /** Archivos con un respaldo pendiente (la app se cerró escribiendo): también necesitan permiso para restaurarse. */
    fun pendingUris(): List<Uri> =
        (workDir().listFiles { f -> f.name.startsWith("pending_") && f.name.endsWith(".txt") } ?: emptyArray())
            .mapNotNull { runCatching { Uri.parse(it.readLines()[0]) }.getOrNull() }

    /** Respaldos fuera de la caché: Android puede vaciar la caché cuando le falta espacio. */
    private fun workDir() = File(context.noBackupFilesDir, "embed").apply { mkdirs() }

    private fun embedOne(work: File, uri: Uri, cover: File, item: Map<String, String>) {
        val (name, path) = info(uri)
        val ext = name.substringAfterLast('.', "").lowercase()
        if (ext !in SUPPORTED) throw IllegalStateException("formato .$ext no admite carátula")
        // Un nombre distinto por archivo: el respaldo de uno nunca pisa el de otro.
        val key = (uri.lastPathSegment ?: "x").replace(Regex("[^A-Za-z0-9._-]"), "_")
        val backup = File(work, "backup_$key.$ext")
        val output = File(work, "out_$key.$ext")
        val marker = File(work, "pending_$key.txt")
        // Sigue pendiente de restaurar (recoverPending no pudo): el archivo está cortado y el respaldo es
        // la única copia buena. No se toca hasta que se restaure.
        if (marker.exists()) throw IllegalStateException("el original está pendiente de restaurar; se reintentará")
        output.delete()
        var writing = false
        try {
            context.contentResolver.openInputStream(uri)!!.use { i -> backup.outputStream().use { i.copyTo(it) } }
            val originalSize = sizeOf(uri)
            if (backup.length() == 0L || backup.length() != originalSize) {
                throw IllegalStateException("no se pudo copiar el archivo original")
            }
            // Espacio: el respaldo y el archivo nuevo, y el destino solo necesita lo que crece.
            if (work.usableSpace < backup.length() * 2 + MARGIN) throw IllegalStateException("poco espacio libre en el celular")
            run(ffmpegArgs(backup, cover, output, ext))
            if (!output.exists() || output.length() < backup.length() / 2) {
                throw IllegalStateException("FFmpeg no generó el archivo")
            }
            // El archivo nuevo debe poder leerse completo antes de reemplazar el original.
            run(listOf("-v", "error", "-i", output.path, "-map", "0:a", "-c", "copy", "-f", "null", "-"))
            val grow = output.length() - backup.length()
            val dir = path?.let { File(it).parentFile }
            if (grow > 0 && dir != null && dir.usableSpace < grow + MARGIN) throw IllegalStateException("poco espacio libre en el celular")

            marker.writeText("$uri\n${backup.path}\n${output.length()}")
            writing = true
            write(uri, output, item)
            if (sizeOf(uri) != output.length()) throw IllegalStateException("el archivo quedó incompleto")
            writing = false
        } catch (e: Exception) {
            if (writing) {
                // Se restaura el original. Si tampoco se logra, se deja el respaldo y la marca para reintentar luego.
                val restored = try {
                    write(uri, backup, emptyMap())
                    sizeOf(uri) == backup.length()
                } catch (_: Exception) {
                    false
                }
                if (restored) {
                    marker.delete()
                    backup.delete()
                } else {
                    output.delete()
                    throw IllegalStateException("${e.message}; no se pudo restaurar, el respaldo queda en la app y se reintentará")
                }
            } else {
                marker.delete()
                backup.delete()
            }
            output.delete()
            throw e
        }
        marker.delete()
        backup.delete()
        output.delete()
        // La carátula guardada en caché ("sin carátula") ya no vale.
        val id = uri.lastPathSegment
        File(File(context.cacheDir, "local_art"), "$id.none").delete()
        File(File(context.cacheDir, "local_art"), "$id.jpg").delete()
        if (path != null) MediaScannerConnection.scanFile(context, arrayOf(path), null, null)
    }

    /** Escribe [source] sobre el archivo [uri] y lo manda al disco. Los "debug…" son solo para pruebas. */
    private fun write(uri: Uri, source: File, item: Map<String, String>) {
        val failAt = item["debugFailAt"]?.toLongOrNull()
        val crashAt = item["debugCrashAt"]?.toLongOrNull()
        val pfd = context.contentResolver.openFileDescriptor(uri, "wt") ?: throw IllegalStateException("no se pudo abrir el archivo")
        pfd.use {
            java.io.FileOutputStream(it.fileDescriptor).use { o ->
                source.inputStream().use { i ->
                    val buf = ByteArray(64 * 1024)
                    var total = 0L
                    while (true) {
                        val n = i.read(buf)
                        if (n < 0) break
                        o.write(buf, 0, n)
                        total += n
                        if (failAt != null && total >= failAt) throw java.io.IOException("fallo simulado (prueba)")
                        if (crashAt != null && total >= crashAt) {
                            o.flush()
                            Runtime.getRuntime().halt(9) // simula que la app se cierra a mitad de la escritura
                        }
                    }
                }
                o.flush()
                o.fd.sync()
            }
        }
    }

    private fun sizeOf(uri: Uri): Long =
        context.contentResolver.openFileDescriptor(uri, "r")?.use { it.statSize } ?: throw IllegalStateException("no se pudo leer el archivo")

    /**
     * Si la app se cerró mientras escribía una carátula, el archivo pudo quedar cortado. Con cada
     * respaldo pendiente: si el archivo no llegó al tamaño que debía tener (tercera línea de la marca)
     * se restaura el original. Compararlo con el respaldo no basta: el archivo nuevo suele ser más
     * grande (lleva la carátula) y, cortado cerca del final, ya supera al original. Las marcas de la
     * 1.0.4 no traen ese tamaño: con ellas se compara con el respaldo.
     */
    private fun recoverPending(work: File) {
        for (marker in work.listFiles { f -> f.name.startsWith("pending_") && f.name.endsWith(".txt") } ?: emptyArray()) {
            try {
                val lines = marker.readLines()
                val uri = Uri.parse(lines[0])
                val backup = File(lines[1])
                if (!backup.exists()) {
                    marker.delete()
                    continue
                }
                val expected = lines.getOrNull(2)?.toLongOrNull() ?: backup.length()
                val current = try { sizeOf(uri) } catch (_: Exception) { -1L }
                if (current >= expected) {
                    marker.delete()
                    backup.delete()
                    continue
                }
                write(uri, backup, emptyMap())
                if (sizeOf(uri) == backup.length()) {
                    Log.w("DRCOVER", "archivo restaurado desde el respaldo: $uri")
                    marker.delete()
                    backup.delete()
                }
            } catch (e: Exception) {
                Log.w("DRCOVER", "no se pudo restaurar $marker: $e") // se reintenta la próxima vez
            }
        }
    }

    private fun info(uri: Uri): Pair<String, String?> {
        @Suppress("DEPRECATION")
        val cols = arrayOf(MediaStore.MediaColumns.DISPLAY_NAME, MediaStore.MediaColumns.DATA)
        context.contentResolver.query(uri, cols, null, null, null)?.use { c ->
            if (c.moveToFirst()) return (c.getString(0) ?: "") to c.getString(1)
        }
        throw IllegalStateException("no se encontró el archivo")
    }

    private fun ffmpegArgs(input: File, cover: File, output: File, ext: String): List<String> {
        val args = mutableListOf(
            "-y", "-i", input.path, "-i", cover.path,
            "-map", "0:a", "-map", "1:0",
            "-c:a", "copy", "-c:v", "mjpeg",
            // Cuadrada, recortada al centro (las miniaturas de YouTube son 16:9).
            "-vf", "crop=min(iw\\,ih):min(iw\\,ih),scale=600:600",
            "-disposition:v", "attached_pic",
            "-metadata:s:v", "title=Album cover", "-metadata:s:v", "comment=Cover (front)",
        )
        if (ext == "mp3") args += listOf("-id3v2_version", "3")
        args += output.path
        return args
    }

    private fun run(args: List<String>) {
        val bin = File(context.applicationInfo.nativeLibraryDir, "libffmpeg.so")
        val packages = File(context.noBackupFilesDir, "youtubedl-android/packages")
        val pb = ProcessBuilder(listOf(bin.path) + args).redirectErrorStream(true)
        pb.environment()["LD_LIBRARY_PATH"] =
            "${packages.path}/python/usr/lib:${packages.path}/ffmpeg/usr/lib"
        val p = pb.start()
        val log = p.inputStream.bufferedReader().readText()
        if (!p.waitFor(180, TimeUnit.SECONDS)) {
            p.destroy()
            throw IllegalStateException("FFmpeg tardó demasiado")
        }
        if (p.exitValue() != 0) throw IllegalStateException("FFmpeg: ${log.takeLast(300)}")
    }

    private companion object {
        val SUPPORTED = setOf("mp3", "m4a", "mp4", "flac")
        const val MARGIN = 20L * 1024 * 1024
    }
}
