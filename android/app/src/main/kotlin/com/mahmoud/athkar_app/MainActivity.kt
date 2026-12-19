package com.mahmoud.athkar_app

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.hardware.GeomagneticField
import android.location.Geocoder
import java.util.Locale
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "athkar/geomagnetic"
    private val systemChannelName = "athkar/system"
    private val audioChannelName = "athkar/audio"
    private val locationChannelName = "athkar/location"

    private var player: MediaPlayer? = null
    private var audioChannel: MethodChannel? = null
    private var pendingPlayback: MethodChannel.Result? = null
    private var pendingPick: MethodChannel.Result? = null
    private val pickRequestCode = 4711

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "declination" -> {
                        val lat = call.argument<Double>("latitude") ?: 0.0
                        val lon = call.argument<Double>("longitude") ?: 0.0
                        val alt = call.argument<Double>("altitude") ?: 0.0
                        val millis = call.argument<Long>("timestampMillis")
                            ?: System.currentTimeMillis()
                        val field = GeomagneticField(
                            lat.toFloat(),
                            lon.toFloat(),
                            alt.toFloat(),
                            millis,
                        )
                        result.success(field.declination.toDouble())
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, systemChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openNotificationSettings" -> {
                        try {
                            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                            } else {
                                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                                    .setData(Uri.parse("package:$packageName"))
                            }
                            startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                            result.success(true)
                        } catch (e: ActivityNotFoundException) {
                            result.error("no_settings_screen", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        val audio = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            audioChannelName,
        )
        audioChannel = audio
        audio.setMethodCallHandler { call, result ->
                when (call.method) {
                    "playRaw" -> {
                        val name = call.argument<String>("name")
                        if (name == null) {
                            result.error("bad_args", "name required", null)
                        } else {
                            val resId = resources.getIdentifier(name, "raw", packageName)
                            if (resId == 0) {
                                result.error("not_found", "no raw resource: $name", null)
                            } else {
                                stopPlayer()
                                player = MediaPlayer.create(this, resId)
                                attachPlayer(player)
                                player?.start()
                                result.success(true)
                            }
                        }
                    }
                    "playFile" -> {
                        val path = call.argument<String>("path")
                        if (path == null || !File(path).exists()) {
                            result.error("not_found", "no such file", null)
                        } else {
                            try {
                                stopPlayer()
                                player = MediaPlayer().apply {
                                    setDataSource(path)
                                    prepare()
                                    start()
                                }
                                attachPlayer(player)
                                result.success(true)
                            } catch (e: Exception) {
                                result.error("play_failed", e.message, null)
                            }
                        }
                    }
                    "playRawAwait" -> {
                        // بيشغّل الصوت ويرجّع النتيجة لما يخلص (أو يتوقف)،
                        // عشان الزرار يعرف يفضل «إيقاف» لحد ما الصوت يخلص.
                        val name = call.argument<String>("name")
                        val resId = if (name == null) 0 else {
                            resources.getIdentifier(name, "raw", packageName)
                        }
                        if (resId == 0) {
                            result.success(false)
                        } else {
                            stopPlayer()
                            pendingPlayback = result
                            val mp = MediaPlayer.create(this, resId)
                            player = mp
                            mp?.setOnCompletionListener { finished ->
                                if (player === finished) {
                                    player = null
                                    finished.release()
                                    finishPlayback(true)
                                }
                            }
                            mp?.start()
                            if (mp == null) finishPlayback(false)
                        }
                    }
                    "hasRaw" -> {
                        val name = call.argument<String>("name")
                        val resId = if (name == null) 0 else {
                            resources.getIdentifier(name, "raw", packageName)
                        }
                        result.success(resId != 0)
                    }
                    "stop" -> {
                        stopPlayer()
                        result.success(true)
                    }
                    "pickAudio" -> {
                        if (pendingPick != null) {
                            result.error("busy", "picker already open", null)
                        } else {
                            pendingPick = result
                            startAudioPicker()
                        }
                    }
                    "contentUri" -> {
                        val path = call.argument<String>("path")
                        if (path == null || !File(path).exists()) {
                            result.success(null)
                        } else {
                            try {
                                val uri = FileProvider.getUriForFile(
                                    this,
                                    "$packageName.fileprovider",
                                    File(path),
                                )
                                result.success(uri.toString())
                            } catch (e: Exception) {
                                result.error("no_uri", e.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, locationChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "reverseGeocode" -> {
                        val lat = call.argument<Double>("latitude")
                        val lon = call.argument<Double>("longitude")
                        if (lat == null || lon == null) {
                            result.error("bad_args", "latitude/longitude required", null)
                            return@setMethodCallHandler
                        }
                        // Geocoder الأصلي محتاج نت وممكن يبطأ، فبننفذه على خيط تاني.
                        Thread {
                            try {
                                @Suppress("DEPRECATION")
                                val addresses = Geocoder(this, Locale("ar"))
                                    .getFromLocation(lat, lon, 1)
                                val address = addresses?.firstOrNull()
                                if (address == null) {
                                    runOnUiThread { result.success(null) }
                                } else {
                                    val label = listOfNotNull(
                                        address.locality?.takeIf { it.isNotBlank() },
                                        address.subAdminArea?.takeIf { it.isNotBlank() },
                                        address.adminArea?.takeIf { it.isNotBlank() },
                                    ).firstOrNull()
                                    runOnUiThread {
                                        result.success(
                                            mapOf(
                                                "label" to label,
                                                "locality" to address.locality,
                                                "subAdminArea" to address.subAdminArea,
                                                "adminArea" to address.adminArea,
                                                "country" to address.countryName,
                                            ),
                                        )
                                    }
                                }
                            } catch (e: Exception) {
                                runOnUiThread {
                                    result.error("geocode_failed", e.message, null)
                                }
                            }
                        }.start()
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /// بيعرّف Flutter إن الصوت خلص لوحده، عشان زرار «إيقاف» يرجع «تجربة»
    /// في الوقت الصح بدل ما يخمّن بعد ٣ ثواني.
    private fun attachPlayer(mp: MediaPlayer?) {
        mp?.setOnCompletionListener { finished ->
            if (player === finished) {
                player = null
                finished.release()
                runOnUiThread { audioChannel?.invokeMethod("onCompleted", null) }
            }
        }
    }

    private fun startAudioPicker() {
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "audio/*"
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        try {
            startActivityForResult(intent, pickRequestCode)
        } catch (e: ActivityNotFoundException) {
            pendingPick?.error("no_picker", e.message, null)
            pendingPick = null
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != pickRequestCode) return
        val pending = pendingPick
        pendingPick = null
        if (pending == null) return

        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            pending.success(null)
            return
        }

        try {
            val displayName = displayNameOf(uri) ?: "adhan.mp3"
            val extension = displayName.substringAfterLast('.', "mp3")
                .lowercase()
                .take(5)
            val dir = File(filesDir, "adhan")
            if (!dir.exists() && !dir.mkdirs()) {
                throw IllegalStateException("cannot create adhan directory")
            }
            // بنحتفظ بنسخة جوه مساحة التطبيق، فالملف بيفضل شغال حتى لو
            // المستخدم مسح الأصل من الجهاز.
            val target = File(dir, "custom_${System.currentTimeMillis()}.$extension")
            contentResolver.openInputStream(uri)?.use { input ->
                target.outputStream().use { output -> input.copyTo(output) }
            } ?: throw IllegalStateException("cannot read picked file")

            // الملف القديم بيتشال بعد ما الجديد اتنسخ بنجاح.
            dir.listFiles()?.forEach { file ->
                if (file.absolutePath != target.absolutePath) file.delete()
            }

            pending.success(
                mapOf(
                    "path" to target.absolutePath,
                    "name" to displayName,
                ),
            )
        } catch (e: Exception) {
            pending.error("copy_failed", e.message, null)
        }
    }

    private fun displayNameOf(uri: Uri): String? {
        contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            val index = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            if (index >= 0 && cursor.moveToFirst()) {
                return cursor.getString(index)
            }
        }
        return null
    }

    private fun finishPlayback(ok: Boolean) {
        val pending = pendingPlayback ?: return
        pendingPlayback = null
        runOnUiThread { pending.success(ok) }
    }

    private fun stopPlayer() {
        // أي تشغيل مستني نتيجة بيتقفل هنا، عشان الواجهة ما تفضلش معلّقة.
        finishPlayback(false)
        player?.let { current ->
            try {
                if (current.isPlaying) current.stop()
            } catch (_: IllegalStateException) {
                // مش مشكلة: اللاعب ممكن يكون خلص.
            }
            current.release()
        }
        player = null
    }

    override fun onDestroy() {
        stopPlayer()
        super.onDestroy()
    }
}
