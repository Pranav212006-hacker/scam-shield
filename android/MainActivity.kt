// Bridge between the Flutter UI and Android: settings, permissions, shared text.
package com.pranavshimpi.scam_shield

import android.app.role.RoleManager
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // Text shared to the app or opened from an alert. Memory only.
    private var pendingText: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        readIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        readIntent(intent)
    }

    override fun onResume() {
        super.onResume()
        AlertSound.stop()
        // If notification access is on but the listener was stopped by the phone, bring it back.
        if (isListenerEnabled()) {
            ScamListenerService.rebind(this, force = !Prefs.of(this).getBoolean(ScamListenerService.LISTENER_ALIVE, false))
        }
    }

    private fun readIntent(i: Intent?) {
        if (i == null) return
        val t = when (i.action) {
            Intent.ACTION_SEND -> if (i.type == "text/plain") i.getStringExtra(Intent.EXTRA_TEXT) else null
            Intent.ACTION_PROCESS_TEXT -> i.getCharSequenceExtra(Intent.EXTRA_PROCESS_TEXT)?.toString()
            Alerts.ACTION_CHECK -> i.getStringExtra(Alerts.EXTRA_TEXT)
            else -> null
        }
        if (!t.isNullOrBlank()) pendingText = t
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "scam_shield/native")
            .setMethodCallHandler { call, result ->
                val prefs = Prefs.of(this)
                try {
                    when (call.method) {
                        "takePendingText" -> {
                            result.success(pendingText)
                            pendingText = null
                        }
                        "status" -> result.success(
                            mapOf(
                                "listener" to isListenerEnabled(),
                                "notifications" to Alerts.canNotify(this),
                                "sdk" to Build.VERSION.SDK_INT,
                                "live_enabled" to prefs.getBoolean(Prefs.LIVE, true),
                                "alert_suspicious" to prefs.getBoolean(Prefs.ALERT_SUSPICIOUS, true),
                                "scam_sound" to prefs.getBoolean(Prefs.SCAM_SOUND, true),
                                "scam_repeat" to prefs.getBoolean(Prefs.SCAM_REPEAT, false),
                                "watch_sms" to prefs.getBoolean("watch_sms", true),
                                "watch_whatsapp" to prefs.getBoolean("watch_whatsapp", true),
                                "watch_telegram" to prefs.getBoolean("watch_telegram", true),
                                "checked" to prefs.getInt(Prefs.STAT_CHECKED, 0),
                                "scams" to prefs.getInt(Prefs.STAT_SCAM, 0),
                                "suspicious" to prefs.getInt(Prefs.STAT_SUSPICIOUS, 0),
                                "calls" to prefs.getInt(Prefs.STAT_CALLS, 0),
                                "call_supported" to (Build.VERSION.SDK_INT >= 29),
                                "call_role" to hasCallRole(),
                                "call_protect" to prefs.getBoolean(Prefs.CALL_PROTECT, true),
                                "silence_risky" to prefs.getBoolean(Prefs.SILENCE_RISKY, false),
                                "watch_wa_calls" to prefs.getBoolean(Prefs.WATCH_WA_CALLS, true),
                                "blocked" to CallGuard.blockedCount(this),
                                "onboarded" to prefs.getBoolean(Prefs.ONBOARDED, false),
                                "lang" to (prefs.getString(Prefs.LANG, "en") ?: "en"),
                            )
                        )
                        "setBool" -> {
                            val key = call.argument<String>("key")
                            val value = call.argument<Boolean>("value")
                            if (key != null && value != null && key in Prefs.BOOL_KEYS) {
                                prefs.edit().putBoolean(key, value).apply()
                            }
                            result.success(null)
                        }
                        "setLang" -> {
                            val lang = call.argument<String>("lang") ?: "en"
                            prefs.edit().putString(Prefs.LANG, lang).apply()
                            Alerts.ensureChannels(this, lang)
                            result.success(null)
                        }
                        "resetStats" -> {
                            prefs.edit().remove(Prefs.STAT_CHECKED).remove(Prefs.STAT_SCAM)
                                .remove(Prefs.STAT_SUSPICIOUS).remove(Prefs.STAT_CALLS).apply()
                            result.success(null)
                        }
                        "requestCallRole" -> {
                            requestCallRole()
                            result.success(null)
                        }
                        "blockNumber" -> result.success(CallGuard.block(this, call.argument<String>("number")))
                        "clearBlocked" -> {
                            CallGuard.clearBlocked(this)
                            result.success(null)
                        }
                        "openListenerSettings" -> {
                            startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                            result.success(null)
                        }
                        "testAlert" -> {
                            Alerts.test(this)
                            result.success(
                                when {
                                    !Alerts.canNotify(this) -> "blocked"
                                    prefs.getBoolean(Prefs.SCAM_SOUND, true) && !AlertSound.soundAllowed(this) -> "silent"
                                    else -> "ok"
                                }
                            )
                        }
                        "openAppSettings" -> {
                            startActivity(
                                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
                            )
                            result.success(null)
                        }
                        "requestNotifications" -> {
                            if (Build.VERSION.SDK_INT >= 33) {
                                requestPermissions(arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), 7)
                            }
                            result.success(null)
                        }
                        "dial" -> {
                            val number = call.argument<String>("number") ?: "1930"
                            startActivity(Intent(Intent.ACTION_DIAL, Uri.parse("tel:$number")))
                            result.success(null)
                        }
                        "openUrl" -> {
                            val url = call.argument<String>("url") ?: ""
                            if (url.startsWith("https://")) startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("native_error", e.message, null)
                }
            }
    }

    private fun hasCallRole(): Boolean {
        if (Build.VERSION.SDK_INT < 29) return false
        val rm = getSystemService(RoleManager::class.java) ?: return false
        return rm.isRoleHeld(RoleManager.ROLE_CALL_SCREENING)
    }

    /** Opens Android's "Set Scam Shield as your caller ID & spam app?" dialog. */
    private fun requestCallRole() {
        if (Build.VERSION.SDK_INT < 29) return
        val rm = getSystemService(RoleManager::class.java) ?: return
        if (!rm.isRoleAvailable(RoleManager.ROLE_CALL_SCREENING) || rm.isRoleHeld(RoleManager.ROLE_CALL_SCREENING)) return
        @Suppress("DEPRECATION")
        startActivityForResult(rm.createRequestRoleIntent(RoleManager.ROLE_CALL_SCREENING), 42)
    }

    private fun isListenerEnabled(): Boolean {
        val enabled = Settings.Secure.getString(contentResolver, "enabled_notification_listeners") ?: return false
        return enabled.contains(packageName)
    }
}
