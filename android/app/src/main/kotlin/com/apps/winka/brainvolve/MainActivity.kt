package com.apps.winka.brainvolve

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.Log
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
    private var reminderChannel: MethodChannel? = null
    private val reminder by lazy { TrainingReminder(applicationContext) }
    private var pendingReminder: PendingReminder? = null

    private data class PendingReminder(
        val minutes: Int,
        val message: String,
        val result: MethodChannel.Result,
    )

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
                    "playRate" -> {
                        val name = call.argument<String>("name")
                        val rate = call.argument<Double>("rate") ?: 1.0
                        result.success(
                            name != null && feedbackSounds?.play(name, rate.toFloat()) == true,
                        )
                    }
                    "richHaptic" -> {
                        // A rising flutter for personal bests on devices with
                        // rich haptics (Android 11+); false lets Dart fall back.
                        result.success(playRichCelebration())
                    }
                    "haptic" -> {
                        // Action-oriented system haptics: CONFIRM for a right
                        // answer, REJECT for a miss (API 30+), with fallbacks.
                        val view = window.decorView
                        val kind = call.arguments as? String
                        val constant = when {
                            android.os.Build.VERSION.SDK_INT >= 30 && kind == "confirm" ->
                                android.view.HapticFeedbackConstants.CONFIRM
                            android.os.Build.VERSION.SDK_INT >= 30 && kind == "reject" ->
                                android.view.HapticFeedbackConstants.REJECT
                            kind == "reject" -> android.view.HapticFeedbackConstants.LONG_PRESS
                            else -> android.view.HapticFeedbackConstants.VIRTUAL_KEY
                        }
                        result.success(view.performHapticFeedback(constant))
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
        reminderChannel = MethodChannel(messenger, "cognivia/training-reminder").also {
            it.setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "read" -> result.success(reminder.state())
                        "schedule" -> {
                            val minutes = call.argument<Int>("minutes")
                            val message = call.argument<String>("message")
                            if (minutes == null || minutes !in 0..1439 ||
                                message.isNullOrBlank() || message.length > 200 ||
                                pendingReminder != null
                            ) {
                                result.error("reminder_unavailable", null, null)
                            } else if (reminder.needsPermission()) {
                                pendingReminder = PendingReminder(minutes, message, result)
                                try {
                                    requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REMINDER_PERMISSION)
                                } catch (error: Exception) {
                                    pendingReminder = null
                                    throw error
                                }
                            } else {
                                result.success(reminder.schedule(minutes, message))
                            }
                        }
                        "cancel" -> result.success(reminder.cancel())
                        "openSettings" -> {
                            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                            } else {
                                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
                            }
                            startActivity(intent)
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    Log.w("CogniviaReminder", "Reminder action failed", error)
                    result.error("reminder_unavailable", null, null)
                }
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
                    } else if (filename == null || exportType(filename) == null) {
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
        reminderChannel?.setMethodCallHandler(null)
        reminderChannel = null
        pendingReminder?.result?.error("reminder_unavailable", null, null)
        pendingReminder = null
        feedbackSounds?.close()
        feedbackSounds = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onPause() {
        feedbackSounds?.stop()
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        try {
            reminder.restore()
        } catch (error: Exception) {
            Log.w("CogniviaReminder", "Reminder could not be restored", error)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != REMINDER_PERMISSION) return
        val pending = pendingReminder ?: return
        pendingReminder = null
        try {
            pending.result.success(reminder.schedule(pending.minutes, pending.message))
        } catch (error: Exception) {
            Log.w("CogniviaReminder", "Reminder could not be scheduled", error)
            pending.result.error("reminder_unavailable", null, null)
        }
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
            .setType(request.filename?.let(::exportType) ?: "*/*")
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
        private const val REMINDER_PERMISSION = 7011
        private const val MAX_BYTES = 4 * 1024 * 1024
        private val EXPORT_TYPES = mapOf(
            "brainvolve-progress.json" to "application/json",
            "brainvolve-history.json" to "application/json",
            "brainvolve-history.csv" to "text/csv",
        )
        private val HISTORY_PART = Regex("brainvolve-history-part-[1-9][0-9]{0,8}\\.(csv|json)")

        private fun exportType(name: String): String? = EXPORT_TYPES[name]
            ?: when (HISTORY_PART.matchEntire(name)?.groupValues?.get(1)) {
                "csv" -> "text/csv"
                "json" -> "application/json"
                else -> null
            }
    }

    private fun playRichCelebration(): Boolean {
        if (android.os.Build.VERSION.SDK_INT < 30) return false
        val vibrator = if (android.os.Build.VERSION.SDK_INT >= 31) {
            getSystemService(android.os.VibratorManager::class.java)?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(android.os.Vibrator::class.java)
        } ?: return false
        val rise = android.os.VibrationEffect.Composition.PRIMITIVE_QUICK_RISE
        val click = android.os.VibrationEffect.Composition.PRIMITIVE_CLICK
        if (!vibrator.areAllPrimitivesSupported(rise, click)) return false
        val effect = android.os.VibrationEffect.startComposition()
            .addPrimitive(rise, 0.6f)
            .addPrimitive(click, 0.8f, 60)
            .addPrimitive(click, 1.0f, 60)
            .compose()
        vibrator.vibrate(effect)
        return true
    }
}
