// Live protection: Android hands us notifications (only after the user grants
// "Notification access"). We check messages from SMS apps, WhatsApp and Telegram
// on the device, in memory, then forget them. Nothing is saved or sent anywhere.
package com.pranavshimpi.scam_shield

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.os.Build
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

    // Some phones (Xiaomi, Vivo, Oppo...) stop the listener in the background.
    // Remember when we are connected, and ask Android to reconnect us if we are dropped.
    override fun onListenerConnected() {
        super.onListenerConnected()
        Prefs.of(this).edit().putBoolean(LISTENER_ALIVE, true).apply()
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        Prefs.of(this).edit().putBoolean(LISTENER_ALIVE, false).apply()
        rebind(this)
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
        if (group == "whatsapp" && isWhatsAppCall(n)) {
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

    // Incoming WhatsApp call from someone who isn't saved in your contacts.
    private val recentCalls = HashMap<String, Long>()

    private fun checkWhatsAppCall(n: Notification) {
        val prefs = Prefs.of(this)
        if (!prefs.getBoolean(Prefs.CALL_PROTECT, true) || !prefs.getBoolean(Prefs.WATCH_WA_CALLS, true)) return
        val info = whatsAppCaller(n) ?: return
        val now = System.currentTimeMillis()
        synchronized(recentCalls) {
            val last = recentCalls[info.key]
            if (last != null && now - last < 90_000) return
            recentCalls[info.key] = now
            if (recentCalls.size > 50) recentCalls.clear()
        }
        val base = if (info.number != null) CallGuard.check(this, info.number) else null
        val reasons = ArrayList(base?.reasons ?: emptyList())
        if (info.video) reasons.add("r_wa_video")
        if (reasons.isEmpty()) return
        val risk = if (base?.risk == CallRisk.HIGH) CallRisk.HIGH else CallRisk.MEDIUM
        Prefs.increment(this, Prefs.STAT_CALLS)
        val h = base?.hash ?: CallGuard.hash(info.number?.let { CallGuard.normalize(it) } ?: info.key)
        CallAlerts.show(this, CallCheck(risk, reasons, h), whatsapp = true)
    }

    companion object {
        const val LISTENER_ALIVE = "listener_alive"

        /** Asks Android to (re)connect the listener. Safe to call when it is already connected. */
        fun rebind(ctx: Context, force: Boolean = false) {
            if (Build.VERSION.SDK_INT < 24) return
            val cn = ComponentName(ctx, ScamListenerService::class.java)
            try {
                if (force) {
                    // Turning the service off and on makes Android bind it again,
                    // which brings it back after aggressive battery managers killed it.
                    val pm = ctx.packageManager
                    pm.setComponentEnabledSetting(cn, android.content.pm.PackageManager.COMPONENT_ENABLED_STATE_DISABLED, android.content.pm.PackageManager.DONT_KILL_APP)
                    pm.setComponentEnabledSetting(cn, android.content.pm.PackageManager.COMPONENT_ENABLED_STATE_ENABLED, android.content.pm.PackageManager.DONT_KILL_APP)
                }
                NotificationListenerService.requestRebind(cn)
            } catch (_: Throwable) {
            }
        }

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

        class WaCaller(val key: String, val number: String?, val video: Boolean)

        fun isWhatsAppCall(n: Notification): Boolean {
            val ex = n.extras
            val template = ex?.getString(Notification.EXTRA_TEMPLATE) ?: ""
            val text = ex?.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: ""
            return n.category == Notification.CATEGORY_CALL || template.contains("CallStyle") ||
                INCOMING.containsMatchIn(text)
        }

        private val PHONE_IN_TEXT = Regex("""\+?\d[\d\s\-()]{7,}\d""")
        // Only "Incoming ... call" text counts, so a chat message mentioning a call isn't mistaken for one.
        private val INCOMING = Regex("""incoming\s+(voice\s+|video\s+|audio\s+)?call|इनकमिंग""", RegexOption.IGNORE_CASE)

        /**
         * Reads an incoming WhatsApp call notification. Returns the caller only if they are
         * NOT a saved contact: WhatsApp shows unsaved callers as a number or as "~Name".
         * The caller can be in the CallStyle "call person" (Android 12+), the title, or the text.
         */
        @Suppress("DEPRECATION")
        fun whatsAppCaller(n: Notification): WaCaller? {
            val ex = n.extras ?: return null
            val title = ex.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim()
            val text = listOfNotNull(
                ex.getCharSequence(Notification.EXTRA_TEXT),
                ex.getCharSequence(Notification.EXTRA_SUB_TEXT),
                ex.getCharSequence(Notification.EXTRA_BIG_TEXT),
            ).joinToString(" ")
            var personName: String? = null
            var personUri: String? = null
            if (Build.VERSION.SDK_INT >= 31) {
                val p = ex.getParcelable<android.os.Parcelable>(Notification.EXTRA_CALL_PERSON) as? android.app.Person
                personName = p?.name?.toString()?.trim()
                personUri = p?.uri
            }
            val template = ex.getString(Notification.EXTRA_TEMPLATE) ?: ""
            val isCall = n.category == Notification.CATEGORY_CALL || template.contains("CallStyle") ||
                INCOMING.containsMatchIn(text)
            if (!isCall) return null

            // The name WhatsApp shows for the caller.
            val shown = listOfNotNull(personName, title).firstOrNull { it.isNotEmpty() } ?: return null
            val unknownByNumber = CallGuard.looksLikeNumber(shown) || PHONE_IN_TEXT.matches(shown)
            val unknownByPushName = shown.startsWith("~")
            if (!unknownByNumber && !unknownByPushName) return null // a saved contact

            val number = when {
                unknownByNumber -> shown
                personUri != null && personUri.startsWith("tel:") -> personUri.removePrefix("tel:")
                else -> PHONE_IN_TEXT.find(text)?.value
            }
            val lower = (text + " " + title.orEmpty()).lowercase()
            val video = ex.getBoolean("android.callIsVideo", false) ||
                "video" in lower || "वीडियो" in lower || "व्हिडिओ" in lower
            return WaCaller(shown, number, video)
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
