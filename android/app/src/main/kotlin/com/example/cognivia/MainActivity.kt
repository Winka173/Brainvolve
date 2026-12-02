package com.example.cognivia

import android.app.Activity
import android.content.Intent
import android.net.Uri
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private data class BackupRequest(
        val result: MethodChannel.Result,
        val limit: Int,
        val bytes: ByteArray?,
        val filename: String? = null,
    )

    private var backupRequest: BackupRequest? = null
    private var feedbackSounds: FeedbackSounds? = null
    private var audioChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val loader = FlutterInjector.instance().flutterLoader()
        feedbackSounds = FeedbackSounds(assets) { path -> loader.getLookupKeyForAsset(path) }
        audioChannel = MethodChannel(messenger, "cognivia/audio").also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "play" -> {
                        val name = call.arguments as? String
                        result.success(name != null && feedbackSounds?.play(name) == true)
                    }
                    "stop" -> {
                        feedbackSounds?.stop()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
        MethodChannel(messenger, "cognivia/storage")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "supportDirectory" -> result.success(noBackupFilesDir.absolutePath)
                    else -> result.notImplemented()
                }
            }
        MethodChannel(messenger, "cognivia/backup").setMethodCallHandler { call, result ->
            when (call.method) {
                "pick" -> {
                    val limit = call.argument<Int>("limit")
                    if (limit == null || limit !in 1..MAX_BYTES) {
                        result.error("file_unavailable", null, null)
                    } else {
                        openBackupPicker(BackupRequest(result, limit, null))
                    }
                }
                "save" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val filename = call.argument<String>("filename")
                    if (bytes == null || bytes.size > MAX_BYTES) {
                        result.error("too_large", null, null)
                    } else if (filename == null || filename !in EXPORT_TYPES) {
                        result.error("file_unavailable", null, null)
                    } else {
                        openBackupPicker(BackupRequest(result, MAX_BYTES, bytes, filename))
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        audioChannel?.setMethodCallHandler(null)
        audioChannel = null
        feedbackSounds?.close()
        feedbackSounds = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onPause() {
        feedbackSounds?.stop()
        super.onPause()
    }

    @Suppress("DEPRECATION")
    private fun openBackupPicker(request: BackupRequest) {
        if (backupRequest != null) {
            request.result.error("picker_busy", null, null)
            return
        }
        val save = request.bytes != null
        val intent = Intent(if (save) Intent.ACTION_CREATE_DOCUMENT else Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType(request.filename?.let(EXPORT_TYPES::getValue) ?: "*/*")
        if (save) intent.putExtra(Intent.EXTRA_TITLE, request.filename)
        try {
            backupRequest = request
            startActivityForResult(intent, BACKUP_PICKER)
        } catch (error: Exception) {
            backupRequest = null
            request.result.error("file_unavailable", null, null)
        }
    }

    @Deprecated("FlutterActivity forwards document-picker results through this callback.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != BACKUP_PICKER) return
        val request = backupRequest ?: return
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            backupRequest = null
            request.result.success(if (request.bytes == null) null else false)
            return
        }
        thread(name = "CogniviaBackup") {
            try {
                val response = if (request.bytes == null) {
                    readBackup(uri, request.limit)
                } else {
                    val output = contentResolver.openOutputStream(uri, "wt")
                        ?: error("Document is unavailable.")
                    output.use { it.write(request.bytes) }
                    true
                }
                runOnUiThread {
                    backupRequest = null
                    request.result.success(response)
                }
            } catch (error: Exception) {
                runOnUiThread {
                    backupRequest = null
                    val code = if (error is BackupTooLarge) "too_large" else "file_unavailable"
                    request.result.error(code, null, null)
                }
            }
        }
    }

    private fun readBackup(uri: Uri, limit: Int): ByteArray {
        val input = contentResolver.openInputStream(uri) ?: error("Document is unavailable.")
        return input.use {
            val output = ByteArrayOutputStream()
            val buffer = ByteArray(8192)
            while (true) {
                val count = it.read(buffer)
                if (count == -1) break
                if (output.size() + count > limit) throw BackupTooLarge()
                output.write(buffer, 0, count)
            }
            output.toByteArray()
        }
    }

    private class BackupTooLarge : Exception()

    companion object {
        private const val BACKUP_PICKER = 7308
        private const val MAX_BYTES = 4 * 1024 * 1024
        private val EXPORT_TYPES = mapOf(
            "cognivia-progress.json" to "application/json",
            "cognivia-history.json" to "application/json",
            "cognivia-history.csv" to "text/csv",
        )
    }
}
