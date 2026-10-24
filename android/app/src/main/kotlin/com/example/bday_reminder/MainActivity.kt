package com.example.bday_reminder

import android.content.Intent
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingPick: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Системный выбор мелодии для уведомлений (lib/services/ringtone_service.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bday/ringtone")
            .setMethodCallHandler { call, result ->
                if (call.method != "pick") return@setMethodCallHandler result.notImplemented()
                if (pendingPick != null) return@setMethodCallHandler result.error("busy", null, null)
                pendingPick = result
                val intent = Intent(RingtoneManager.ACTION_RINGTONE_PICKER).apply {
                    putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE,
                        RingtoneManager.TYPE_NOTIFICATION or RingtoneManager.TYPE_RINGTONE)
                    putExtra(RingtoneManager.EXTRA_RINGTONE_TITLE, "Мелодия уведомлений")
                    putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_SILENT, false)
                    putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, true)
                    putExtra(RingtoneManager.EXTRA_RINGTONE_DEFAULT_URI,
                        Settings.System.DEFAULT_NOTIFICATION_URI)
                    call.argument<String>("current")?.let {
                        putExtra(RingtoneManager.EXTRA_RINGTONE_EXISTING_URI, Uri.parse(it))
                    }
                }
                startActivityForResult(intent, PICK_RINGTONE)
            }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK_RINGTONE) return
        val result = pendingPick ?: return
        pendingPick = null
        val uri: Uri? = if (resultCode != RESULT_OK || data == null) null
        else if (Build.VERSION.SDK_INT >= 33)
            data.getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI, Uri::class.java)
        else @Suppress("DEPRECATION") data.getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
        if (uri == null) return result.success(null)
        val title = if (uri == Settings.System.DEFAULT_NOTIFICATION_URI) "По умолчанию"
        else RingtoneManager.getRingtone(this, uri)?.getTitle(this) ?: "Мелодия"
        result.success(mapOf("uri" to uri.toString(), "title" to title))
    }

    companion object {
        private const val PICK_RINGTONE = 4201
    }
}
