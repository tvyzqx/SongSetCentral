package app.tvelope.songsetcentral

import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private var voiceMonitor: VoiceMonitor? = null
    private var audioFileMaker: AudioFileMaker? = null

    /** Reads files the app was opened with, see lib/core/files/opened_file_io.dart. */
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        voiceMonitor = VoiceMonitor(this, flutterEngine.dartExecutor.binaryMessenger)
        audioFileMaker = AudioFileMaker(this, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "app.tvelope.songsetcentral/files",
        ).setMethodCallHandler { call, result ->
            val uri = Uri.parse(call.arguments as String)
            val main = Handler(Looper.getMainLooper())
            when (call.method) {
                "name" -> result.success(nameOf(uri))
                "read" -> thread {
                    try {
                        val bytes = contentResolver.openInputStream(uri)!!.use { it.readBytes() }
                        main.post { result.success(bytes) }
                    } catch (e: Exception) {
                        main.post { result.error("unreadable", e.javaClass.simpleName, null) }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        voiceMonitor?.dispose()
        voiceMonitor = null
        audioFileMaker?.dispose()
        audioFileMaker = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun nameOf(uri: Uri): String? = try {
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
            if (it.moveToFirst()) it.getString(0) else null
        }
    } catch (_: Exception) {
        null
    } ?: uri.lastPathSegment
}
