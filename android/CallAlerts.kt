// The warning shown while a risky call is ringing, with "Block" and "Report" buttons.
package com.pranavshimpi.scam_shield

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.widget.Toast

object CallAlerts {
    private const val CH_CALLS = "call_alerts"
    const val ACTION_BLOCK = "com.pranavshimpi.scam_shield.BLOCK"
    const val EXTRA_HASH = "hash"
    const val EXTRA_ID = "id"

    private fun manager(ctx: Context) = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    fun show(ctx: Context, check: CallCheck, whatsapp: Boolean) {
        if (!Alerts.canNotify(ctx)) return
        val lang = Prefs.of(ctx).getString(Prefs.LANG, "en") ?: "en"
        val nm = manager(ctx)
        if (Build.VERSION.SDK_INT >= 26) {
            nm.createNotificationChannel(
                NotificationChannel(CH_CALLS, Strings.t(lang, "ch_calls"), NotificationManager.IMPORTANCE_HIGH).apply {
                    setSound(null, null) // the ringtone is already playing
                    enableVibration(false)
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                }
            )
        }
        val id = ("call" + check.hash).hashCode()
        val title = when {
            whatsapp -> Strings.t(lang, "wa_call")
            check.risk == CallRisk.HIGH -> Strings.t(lang, "call_high")
            else -> Strings.t(lang, "call_med")
        }
        val body = check.reasons.joinToString(" • ") { Strings.t(lang, it) } + "\n" + Strings.t(lang, "call_advice")

        val block = PendingIntent.getBroadcast(
            ctx, id,
            Intent(ctx, BlockReceiver::class.java).setAction(ACTION_BLOCK).putExtra(EXTRA_HASH, check.hash).putExtra(EXTRA_ID, id),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val report = PendingIntent.getActivity(
            ctx, id + 1,
            Intent(Intent.ACTION_VIEW, Uri.parse("https://sancharsaathi.gov.in")).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val open = PendingIntent.getActivity(
            ctx, id + 2,
            Intent(ctx, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        @Suppress("DEPRECATION")
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(ctx, CH_CALLS)
        else Notification.Builder(ctx).setPriority(Notification.PRIORITY_MAX)
        b.setSmallIcon(Alerts.smallIcon(ctx))
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setColor(if (check.risk == CallRisk.HIGH) 0xFFD32F2F.toInt() else 0xFFEF6C00.toInt())
            .setCategory(Notification.CATEGORY_CALL)
            .setContentIntent(open)
            .setAutoCancel(true)
        if (Build.VERSION.SDK_INT >= 26) b.setTimeoutAfter(120_000)
        @Suppress("DEPRECATION")
        if (!whatsapp) b.addAction(Notification.Action.Builder(0, Strings.t(lang, "act_block"), block).build())
        @Suppress("DEPRECATION")
        b.addAction(Notification.Action.Builder(0, Strings.t(lang, "act_report"), report).build())
        nm.notify(id, b.build())
    }
}

/** "Block" button on a call warning: remembers the number's hash and closes the warning. */
class BlockReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        if (intent.action != CallAlerts.ACTION_BLOCK) return
        val h = intent.getStringExtra(CallAlerts.EXTRA_HASH) ?: return
        CallGuard.blockHash(ctx, h)
        (ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager)
            .cancel(intent.getIntExtra(CallAlerts.EXTRA_ID, 0))
        val lang = Prefs.of(ctx).getString(Prefs.LANG, "en") ?: "en"
        Toast.makeText(ctx, Strings.t(lang, "blocked_toast"), Toast.LENGTH_SHORT).show()
    }
}
