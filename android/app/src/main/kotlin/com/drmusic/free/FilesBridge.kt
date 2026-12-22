package com.drmusic.free

import android.app.Activity
import android.content.Intent
import android.net.Uri
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/**
 * Guardar y abrir archivos con el selector de Android (sin permisos de almacenamiento):
 * el usuario elige dónde guardar la copia de seguridad y qué archivo importar.
 */
class FilesBridge(private val activity: Activity, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {

    private val io = Executors.newSingleThreadExecutor()
    private var pending: MethodChannel.Result? = null
    private var pendingText: String? = null
    private var pendingCovers: List<Map<String, String>>? = null
    private val embedder by lazy { CoverEmbedder(activity.applicationContext) }

    init {
        MethodChannel(messenger, "drmusic/files").setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (pending != null) {
            result.error("BUSY", "Ya hay un selector de archivos abierto", null)
            return
        }
        when (call.method) {
            // Crea el archivo donde el usuario elija y escribe el texto. Devuelve el nombre o null si canceló.
            "saveText" -> {
                pending = result
                pendingText = call.argument<String>("text")
                val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = call.argument<String>("mime") ?: "application/json"
                    putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
                }
                launch { activity.startActivityForResult(intent, REQUEST_SAVE) }
            }
            // Abre un archivo elegido por el usuario y devuelve su texto (null si canceló).
            "openText" -> {
                pending = result
                val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    // Algunos gestores no reconocen .json como application/json: se aceptan todos.
                    type = "*/*"
                }
                launch { activity.startActivityForResult(intent, REQUEST_OPEN) }
            }
            // Guarda carátulas dentro de los archivos (pide permiso a Android para modificarlos).
            "embedCovers" -> {
                @Suppress("UNCHECKED_CAST")
                val items = (call.argument<List<Map<String, String>>>("items") ?: emptyList())
                // Con un respaldo pendiente (la app se cerró a mitad de una escritura) se pide permiso también
                // para ese archivo, aunque no haya carátulas nuevas, para poder restaurarlo.
                val uris = (items.map { Uri.parse(it["uri"]) } + embedder.pendingUris()).distinct()
                if (uris.isEmpty()) {
                    result.success(mapOf("ok" to 0, "failed" to emptyList<Any>()))
                    return
                }
                val request = embedder.writeRequest(uris)
                pending = result
                pendingCovers = items
                if (request == null) {
                    onActivityResult(REQUEST_WRITE, Activity.RESULT_OK, null)
                } else {
                    launch { activity.startIntentSenderForResult(request.intentSender, REQUEST_WRITE, null, 0, 0, 0) }
                }
            }
            else -> result.notImplemented()
        }
    }

    /**
     * Abre un selector o permiso de Android. Si no se puede (p. ej. el celular no tiene selector de
     * archivos), avisa el error y libera el puente: si no, todo lo demás respondería "BUSY".
     */
    private fun launch(start: () -> Unit) {
        try {
            start()
        } catch (e: Exception) {
            val result = pending
            pending = null
            pendingText = null
            pendingCovers = null
            result?.error("IO", e.message ?: "$e", null)
        }
    }

    /** Lo llama MainActivity.onActivityResult. Devuelve true si era de este puente. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode == REQUEST_WRITE) {
            val result = pending ?: return true
            val items = pendingCovers ?: emptyList()
            pending = null
            pendingCovers = null
            if (resultCode != Activity.RESULT_OK) {
                result.success(mapOf("ok" to 0, "failed" to emptyList<Any>(), "cancelled" to true))
                return true
            }
            io.execute {
                // Sin este catch, un error al preparar FFmpeg cerraba la app.
                try {
                    val value = embedder.embed(items)
                    activity.runOnUiThread { result.success(value) }
                } catch (e: Exception) {
                    activity.runOnUiThread { result.error("IO", e.message ?: "$e", null) }
                }
            }
            return true
        }
        if (requestCode != REQUEST_SAVE && requestCode != REQUEST_OPEN) return false
        val result = pending ?: return true
        val text = pendingText
        pending = null
        pendingText = null
        val uri: Uri? = if (resultCode == Activity.RESULT_OK) data?.data else null
        if (uri == null) {
            result.success(null)
            return true
        }
        io.execute {
            try {
                val value: String? = if (requestCode == REQUEST_SAVE) {
                    activity.contentResolver.openOutputStream(uri, "wt")!!.use { it.write((text ?: "").toByteArray()) }
                    uri.lastPathSegment?.substringAfterLast('/') ?: "copia"
                } else {
                    activity.contentResolver.openInputStream(uri)!!.use { input ->
                        // Se lee como mucho MAX_BYTES + 1: un archivo enorme no llena la memoria.
                        val bytes = readLimited(input, MAX_BYTES + 1)
                        if (bytes.size > MAX_BYTES) throw IllegalArgumentException("El archivo es demasiado grande")
                        String(bytes)
                    }
                }
                activity.runOnUiThread { result.success(value) }
            } catch (e: Exception) {
                activity.runOnUiThread { result.error("IO", e.message ?: "$e", null) }
            }
        }
        return true
    }

    /** Lee hasta [limit] bytes (sin cargar el resto del archivo). */
    private fun readLimited(input: java.io.InputStream, limit: Int): ByteArray {
        val out = java.io.ByteArrayOutputStream()
        val buf = ByteArray(64 * 1024)
        while (out.size() < limit) {
            val n = input.read(buf, 0, minOf(buf.size, limit - out.size()))
            if (n < 0) break
            out.write(buf, 0, n)
        }
        return out.toByteArray()
    }

    companion object {
        private const val REQUEST_SAVE = 7301
        private const val REQUEST_OPEN = 7302
        private const val REQUEST_WRITE = 7303
        private const val MAX_BYTES = 50 * 1024 * 1024
    }
}
