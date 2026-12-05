// Shows the alert notification. SCAM = heads-up alert; SUSPICIOUS = silent notification.
package com.pranavshimpi.scam_shield

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build

object Alerts {
    const val ACTION_CHECK = "com.pranavshimpi.scam_shield.CHECK"
    const val EXTRA_TEXT = "check_text"
    private const val CH_SCAM = "scam_alerts"
    private const val CH_SUS = "suspicious_alerts"

    private fun manager(ctx: Context) = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    fun ensureChannels(ctx: Context, lang: String) {
        if (Build.VERSION.SDK_INT < 26) return
        val nm = manager(ctx)
        nm.createNotificationChannel(
            NotificationChannel(CH_SCAM, Strings.t(lang, "ch_scam"), NotificationManager.IMPORTANCE_HIGH)
        )
        nm.createNotificationChannel(
            NotificationChannel(CH_SUS, Strings.t(lang, "ch_sus"), NotificationManager.IMPORTANCE_LOW)
        )
    }

    fun canNotify(ctx: Context): Boolean =
        Build.VERSION.SDK_INT < 33 ||
            ctx.checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED

    fun show(ctx: Context, r: Analysis, group: String, text: String) {
        if (!canNotify(ctx)) return
        val lang = Prefs.of(ctx).getString(Prefs.LANG, "en") ?: "en"
        ensureChannels(ctx, lang)
        val scam = r.verdict == Verdict.SCAM

        // Tapping the alert opens Scam Shield with this message (kept in memory only).
        val open = Intent(ctx, MainActivity::class.java).apply {
            action = ACTION_CHECK
            putExtra(EXTRA_TEXT, text)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val id = (group + text).hashCode()
        val pi = PendingIntent.getActivity(
            ctx, id, open, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val title = Strings.t(lang, if (scam) "scam" else "suspicious") + " · " + Strings.t(lang, group)
        val reasons = r.flags.take(2).map { Strings.t(lang, it) }.filter { it.isNotEmpty() }
        val body = (if (reasons.isEmpty()) "" else reasons.joinToString(" • ") + "\n") + Strings.t(lang, "advice")

        val b = if (Build.VERSION.SDK_INT >= 26) {
            Notification.Builder(ctx, if (scam) CH_SCAM else CH_SUS)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(ctx).apply {
                setPriority(if (scam) Notification.PRIORITY_HIGH else Notification.PRIORITY_LOW)
                if (scam) setDefaults(Notification.DEFAULT_ALL)
            }
        }
        b.setSmallIcon(android.R.drawable.stat_sys_warning)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setColor(if (scam) 0xFFD32F2F.toInt() else 0xFFEF6C00.toInt())
            .setContentIntent(pi)
            .setAutoCancel(true)
            .setVisibility(Notification.VISIBILITY_PRIVATE) // no details on the lock screen
        manager(ctx).notify(id, b.build())
    }
}
