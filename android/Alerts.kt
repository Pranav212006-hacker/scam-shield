// Shows the alert notification.
// SCAM       -> heads-up alert with its own alarm sound + strong vibration
//               (optionally repeats until you look at it)
// SUSPICIOUS -> silent notification
package com.pranavshimpi.scam_shield

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build

object Alerts {
    const val ACTION_CHECK = "com.pranavshimpi.scam_shield.CHECK"
    const val EXTRA_TEXT = "check_text"

    // Channel settings can't be changed after creation, so new behaviour = new ids.
    private const val CH_SCAM_SOUND = "scam_alerts_sound_v2"
    private const val CH_SCAM_QUIET = "scam_alerts_vibrate_v2"
    private const val CH_SUS = "suspicious_alerts"
    private val OLD_CHANNELS = listOf("scam_alerts")
    private val VIBRATION = longArrayOf(0, 500, 200, 500, 200, 900)

    private fun manager(ctx: Context) = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    private fun soundUri(ctx: Context): Uri =
        Uri.parse("android.resource://${ctx.packageName}/${rawSoundId(ctx)}")

    // Look up res/raw/scam_alert at runtime, so this file doesn't depend on the generated R class.
    @Suppress("DiscouragedApi")
    private fun rawSoundId(ctx: Context): Int =
        ctx.resources.getIdentifier("scam_alert", "raw", ctx.packageName)

    private fun smallIcon(ctx: Context): Int {
        @Suppress("DiscouragedApi")
        val id = ctx.resources.getIdentifier("ic_stat_shield", "drawable", ctx.packageName)
        return if (id != 0) id else android.R.drawable.stat_sys_warning
    }

    fun ensureChannels(ctx: Context, lang: String) {
        if (Build.VERSION.SDK_INT < 26) return
        val nm = manager(ctx)
        OLD_CHANNELS.forEach { nm.deleteNotificationChannel(it) }

        val sound = NotificationChannel(CH_SCAM_SOUND, Strings.t(lang, "ch_scam"), NotificationManager.IMPORTANCE_HIGH).apply {
            description = Strings.t(lang, "ch_scam_desc")
            setSound(
                soundUri(ctx),
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION_EVENT)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            enableVibration(true)
            vibrationPattern = VIBRATION
            enableLights(true)
            lightColor = Color.RED
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }
        val quiet = NotificationChannel(CH_SCAM_QUIET, Strings.t(lang, "ch_scam_quiet"), NotificationManager.IMPORTANCE_HIGH).apply {
            setSound(null, null)
            enableVibration(true)
            vibrationPattern = VIBRATION
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }
        val sus = NotificationChannel(CH_SUS, Strings.t(lang, "ch_sus"), NotificationManager.IMPORTANCE_LOW)
        nm.createNotificationChannel(sound)
        nm.createNotificationChannel(quiet)
        nm.createNotificationChannel(sus)
    }

    fun canNotify(ctx: Context): Boolean =
        Build.VERSION.SDK_INT < 33 ||
            ctx.checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED

    fun show(ctx: Context, r: Analysis, group: String, text: String) {
        if (!canNotify(ctx)) return
        val prefs = Prefs.of(ctx)
        val lang = prefs.getString(Prefs.LANG, "en") ?: "en"
        ensureChannels(ctx, lang)
        val scam = r.verdict == Verdict.SCAM
        val withSound = prefs.getBoolean(Prefs.SCAM_SOUND, true)
        val repeat = prefs.getBoolean(Prefs.SCAM_REPEAT, false)

        // Tapping the alert opens Scam Shield with this message (kept in memory only).
        val open = Intent(ctx, MainActivity::class.java).apply {
            action = ACTION_CHECK
            putExtra(EXTRA_TEXT, text)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val id = (group + text).hashCode()
        val pi = PendingIntent.getActivity(ctx, id, open, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

        val title = Strings.t(lang, if (scam) "scam" else "suspicious") + " · " + Strings.t(lang, group)
        val reasons = r.flags.take(2).map { Strings.t(lang, it) }.filter { it.isNotEmpty() }
        val body = (if (reasons.isEmpty()) "" else reasons.joinToString(" • ") + "\n") + Strings.t(lang, "advice")
        val color = if (scam) 0xFFD32F2F.toInt() else 0xFFEF6C00.toInt()
        val channel = when {
            !scam -> CH_SUS
            withSound -> CH_SCAM_SOUND
            else -> CH_SCAM_QUIET
        }

        fun builder(): Notification.Builder =
            if (Build.VERSION.SDK_INT >= 26) {
                Notification.Builder(ctx, channel)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(ctx).apply {
                    if (scam) {
                        setPriority(Notification.PRIORITY_MAX)
                        if (withSound) setSound(soundUri(ctx))
                        setVibrate(VIBRATION)
                    } else {
                        setPriority(Notification.PRIORITY_LOW)
                    }
                }
            }

        // Lock screen shows only the warning title - never reasons or message text.
        val publicVersion = builder()
            .setSmallIcon(smallIcon(ctx))
            .setContentTitle(title)
            .setColor(color)
            .build()

        val b = builder()
            .setSmallIcon(smallIcon(ctx))
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setColor(color)
            .setContentIntent(pi)
            .setAutoCancel(true)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setPublicVersion(publicVersion)
        if (scam) b.setCategory(Notification.CATEGORY_ALARM)

        val n = b.build()
        // "Keep ringing until I check": sound repeats until the alert is opened or dismissed.
        if (scam && withSound && repeat) n.flags = n.flags or Notification.FLAG_INSISTENT
        manager(ctx).notify(id, n)
    }

    /** Sample alert so the user can hear and see what a scam warning looks like. */
    fun test(ctx: Context) {
        val lang = Prefs.of(ctx).getString(Prefs.LANG, "en") ?: "en"
        show(
            ctx,
            Analysis(Verdict.SCAM, 0.99, listOf("link", "threat"), "kyc"),
            "sms",
            Strings.t(lang, "test_msg")
        )
    }
}
