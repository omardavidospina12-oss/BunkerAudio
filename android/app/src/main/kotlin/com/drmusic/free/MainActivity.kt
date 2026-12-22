package com.drmusic.free

import android.content.Intent
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine

// AudioServiceActivity permite que el reproductor siga sonando en segundo plano
// y se controle desde la notificación y la pantalla de bloqueo.
class MainActivity : AudioServiceActivity() {
    private var files: FilesBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        files = FilesBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        YtDlpBridge(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
        SystemBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        LocalMusicBridge(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
    }

    @Deprecated("startActivityForResult es lo que usa el selector de archivos de FilesBridge")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (files?.onActivityResult(requestCode, resultCode, data) == true) return
        super.onActivityResult(requestCode, resultCode, data)
    }
}
