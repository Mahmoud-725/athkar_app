package com.mahmoud.athkar_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugins.GeneratedPluginRegistrant

/**
 * بعد إعادة تشغيل الموبايل أو تحديث التطبيق.
 *
 * بلجن الإشعارات بيرجّع المنبهات المحفوظة زي ما هي، وأي منبه وقته عدّى
 * بينفّذ على طول — وده اللي كان بيخلّي الأذان يضرب في وقت غلط والتطبيق
 * مقفول. هنا بنمسح الكاش القديم خالص، وبعدها بنشغّل جزء Dart في الخلفية
 * يحسب المواقيت من جديد ويسجّل الأيام الجاية بس (أي وقت عدّى بيتخطى).
 */
class AdhanBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action != Intent.ACTION_BOOT_COMPLETED &&
            action != Intent.ACTION_MY_PACKAGE_REPLACED &&
            action != "android.intent.action.QUICKBOOT_POWERON" &&
            action != Intent.ACTION_TIME_CHANGED &&
            action != Intent.ACTION_TIMEZONE_CHANGED &&
            action != Intent.ACTION_DATE_CHANGED
        ) {
            return
        }

        val appContext = context.applicationContext

        // ١) الكاش القديم بيتشال: مفيش منبه قديم هيتنفذ تاني.
        appContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .remove(CACHE_KEY)
            .apply()

        // ٢) محرك Flutter في الخلفية يعيد الحساب والجدولة.
        try {
            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(appContext)
            loader.ensureInitializationComplete(appContext, null)
            val engine = FlutterEngine(appContext)
            GeneratedPluginRegistrant.registerWith(engine)
            engine.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint(loader.findAppBundlePath(), ENTRYPOINT),
            )
            // بنقفل المحرك بعد ما يخلص (أو بعد ٣٠ ثانية على الأقصى).
            Handler(Looper.getMainLooper()).postDelayed({ engine.destroy() }, 30_000L)
        } catch (_: Throwable) {
            // لو حصلت مشكلة، التطبيق بيعيد الجدولة أول ما يتفتح.
        }
    }

    private companion object {
        const val PREFS_NAME = "scheduled_notifications"
        const val CACHE_KEY = "scheduled_notifications"
        const val ENTRYPOINT = "adhanBootReschedule"
    }
}
