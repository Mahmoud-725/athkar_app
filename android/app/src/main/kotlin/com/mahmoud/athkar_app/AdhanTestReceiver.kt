package com.mahmoud.athkar_app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat

/**
 * منبه اختبار: بيتضبط بنفس آلية المنبهات الحقيقية (AlarmManager دقيق) عشان
 * نتأكد إن النظام بيصحّي التطبيق فعلًا والتطبيق مقفول.
 *
 * بيسجّل وقت الوصول في التخزين، وبيطلع إشعار على قناة اختبار — فلو الوقت
 * اتسجل والإشعار ما ظهرش، المشكلة في الإشعارات مش في المنبه.
 */
class AdhanTestReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val at = System.currentTimeMillis()
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putLong(KEY_FIRED_AT, at)
            .apply()

        try {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                manager.createNotificationChannel(
                    NotificationChannel(
                        CHANNEL_ID,
                        "اختبار الجدولة",
                        NotificationManager.IMPORTANCE_HIGH,
                    ),
                )
            }
            val open = PendingIntent.getActivity(
                context,
                0,
                Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val notification = NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(android.R.drawable.ic_popup_reminder)
                .setContentTitle("اختبار الجدولة وصل")
                .setContentText("المنبه اشتغل والتطبيق مقفول. الإشعارات شغالة.")
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setAutoCancel(true)
                .setContentIntent(open)
                .build()
            manager.notify(TEST_NOTIFICATION_ID, notification)
        } catch (_: Throwable) {
            // الإشعار مش هو اللي بنقيسه هنا؛ الوقت اتسجل فوق.
        }
    }

    companion object {
        const val PREFS = "adhan_diagnostics"
        const val KEY_FIRED_AT = "test.firedAt"
        const val KEY_SCHEDULED_AT = "test.scheduledAt"
        const val KEY_FOR = "test.forMillis"
        const val CHANNEL_ID = "adhan_test"
        const val TEST_NOTIFICATION_ID = 9001
        const val REQUEST_CODE = 777
    }
}
