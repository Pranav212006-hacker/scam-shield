// Live protection: Android hands us notifications (only after the user grants
// "Notification access"). We check messages from SMS apps, WhatsApp and Telegram
// on the device, in memory, then forget them. Nothing is saved or sent anywhere.
package com.pranavshimpi.scam_shield

import android.app.Notification
import android.content.Context
import android.os.Bundle
import android.provider.Telephony
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class ScamListenerService : NotificationListenerService() {

    // Short-lived, in-memory list of message fingerprints so the same message
    // isn't checked twice when an app re-posts its notification.
    private val recent = object : LinkedHashMap<Int, Boolean>(64, 0.75f, false) {
        override fun removeEldestEntry(eldest: MutableMap.MutableEntry<Int, Boolean>?) = size > 300
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        try {
            handle(sbn)
        } catch (_: Throwable) {
            // Never crash the listener because of one odd notification.
        }
    }

    // Our own alert was opened or swiped away: stop the alarm.
    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        if (sbn?.packageName == packageName) AlertSound.stop()
    }

    private fun handle(sbn: StatusBarNotification) {
        val prefs = Prefs.of(this)
        val pkg = sbn.packageName ?: return
        if (pkg == packageName) return
        val group = appGroup(this, pkg) ?: return
        val n = sbn.notification ?: return
        // WhatsApp calls are part of call protection (its own switch).
        if (group == "whatsapp" && n.category == Notification.CATEGORY_CALL) {
            checkWhatsAppCall(n)
            return
        }
        if (!prefs.getBoolean(Prefs.LIVE, true)) return
        if (!prefs.getBoolean(Prefs.watchKey(group), true)) return
        if (n.flags and Notification.FLAG_GROUP_SUMMARY != 0) return
        if (n.flags and Notification.FLAG_ONGOING_EVENT != 0) return

        val text = messageText(n.extras) ?: return
        if (text.length < 12) return

        val key = (pkg + "|" + text).hashCode()
        synchronized(recent) {
            if (recent.containsKey(key)) return
            recent[key] = true
        }

        val result = ScamEngine.get(this).analyze(text)
        Prefs.increment(this, Prefs.STAT_CHECKED)
        when (result.verdict) {
            Verdict.SCAM -> {
                Prefs.increment(this, Prefs.STAT_SCAM)
                // Remember the sender (hash only) so a call from them is flagged too.
                CallGuard.rememberScamSender(this, n.extras?.getCharSequence(Notification.EXTRA_TITLE)?.toString())
                Alerts.show(this, result, group, text)
            }
            Verdict.SUSPICIOUS -> {
                Prefs.increment(this, Prefs.STAT_SUSPICIOUS)
                if (prefs.getBoolean(Prefs.ALERT_SUSPICIOUS, true)) Alerts.show(this, result, group, text)
            }
            Verdict.SAFE -> Unit // stay quiet
        }
    }

    // Incoming WhatsApp call from a number that isn't saved in your contacts.
    private val recentCalls = HashMap<String, Long>()

    private fun checkWhatsAppCall(n: Notification) {
        val prefs = Prefs.of(this)
        if (!prefs.getBoolean(Prefs.CALL_PROTECT, true) || !prefs.getBoolean(Prefs.WATCH_WA_CALLS, true)) return
        val caller = n.extras?.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: return
        if (!CallGuard.looksLikeNumber(caller)) return // a saved contact shows a name
        val now = System.currentTimeMillis()
        synchronized(recentCalls) {
            val last = recentCalls[caller]
            if (last != null && now - last < 90_000) return
            recentCalls[caller] = now
            if (recentCalls.size > 50) recentCalls.clear()
        }
        val text = (n.extras?.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: "").lowercase()
        val video = "video" in text || "वीडियो" in text || "व्हिडिओ" in text
        val base = CallGuard.check(this, caller)
        val reasons = ArrayList(base?.reasons ?: emptyList())
        if (video) reasons.add("r_wa_video")
        if (reasons.isEmpty()) return
        val risk = if (base?.risk == CallRisk.HIGH) CallRisk.HIGH else CallRisk.MEDIUM
        Prefs.increment(this, Prefs.STAT_CALLS)
        val h = base?.hash ?: CallGuard.hash(CallGuard.normalize(caller) ?: caller)
        CallAlerts.show(this, CallCheck(risk, reasons, h), whatsapp = true)
    }

    companion object {
        private val SMS_APPS = setOf(
            "com.google.android.apps.messaging", "com.samsung.android.messaging", "com.android.mms",
            "com.android.messaging", "com.oneplus.mms", "com.truecaller", "com.motorola.messaging",
            "com.coloros.mms", "com.miui.smsextra",
        )
        private val WHATSAPP = setOf("com.whatsapp", "com.whatsapp.w4b")
        private val TELEGRAM = setOf("org.telegram.messenger", "org.thunderdog.challegram", "org.telegram.plus")

        fun appGroup(ctx: Context, pkg: String): String? {
            if (pkg in WHATSAPP) return "whatsapp"
            if (pkg in TELEGRAM) return "telegram"
            if (pkg in SMS_APPS) return "sms"
            val defaultSms = try {
                Telephony.Sms.getDefaultSmsPackage(ctx)
            } catch (_: Throwable) {
                null
            }
            return if (defaultSms != null && defaultSms == pkg) "sms" else null
        }

        @Suppress("DEPRECATION")
        fun messageText(extras: Bundle?): String? {
            if (extras == null) return null
            // Chat apps (MessagingStyle): take the newest message.
            val msgs = extras.getParcelableArray(Notification.EXTRA_MESSAGES)
            if (msgs != null && msgs.isNotEmpty()) {
                val last = msgs.last() as? Bundle
                val t = last?.getCharSequence("text")?.toString()?.trim()
                if (!t.isNullOrEmpty()) return t
            }
            val big = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim()
            if (!big.isNullOrEmpty()) return big
            return extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim()
        }
    }
}
