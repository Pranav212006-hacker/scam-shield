// Call protection rules. Works offline on the phone number only.
// Remembers numbers ONLY as one-way hashes (scam senders you received, numbers you blocked):
// the real numbers are never stored.
package com.pranavshimpi.scam_shield

import android.content.Context
import java.security.MessageDigest

enum class CallRisk { HIGH, MEDIUM }

class CallCheck(val risk: CallRisk, val reasons: List<String>, val hash: String)

object CallGuard {
    private const val KEY_SCAM_SENDERS = "scam_senders"
    private const val KEY_BLOCKED = "blocked_numbers"
    private const val MAX_REMEMBERED = 300

    // Country codes often used for scam calls to India (longest first).
    private val RISKY_CODES = listOf(
        "855", "856", "880", "254", "255", "234", "233", "251", "92", "84", "95", "62", "63",
    )

    /** Turns any number format into +<country><number>, or null if it isn't a phone number. */
    fun normalize(raw: String?): String? {
        if (raw == null) return null
        val plus = raw.trim().startsWith("+")
        val d = raw.filter { it.isDigit() }
        if (d.length < 3) return null
        return when {
            plus -> "+$d"
            d.startsWith("00") && d.length > 6 -> "+" + d.substring(2)
            d.length == 10 && d[0] in '6'..'9' -> "+91$d"
            d.length == 11 && d[0] == '0' -> "+91" + d.substring(1)
            d.length == 12 && d.startsWith("91") -> "+$d"
            else -> d
        }
    }

    /** True for TRAI's 140 (promotional) and 1600/1601 (banks, govt) series: never tagged or blocked. */
    private fun isRegulatedSeries(n: String): Boolean {
        val local = n.removePrefix("+91")
        return local.startsWith("140") || local.startsWith("1600") || local.startsWith("1601")
    }

    fun looksLikeNumber(text: String?): Boolean =
        text != null && Regex("""^\+?[\d\s\-()]{8,}$""").matches(text.trim())

    fun hash(normalized: String): String {
        val md = MessageDigest.getInstance("SHA-256")
        val bytes = md.digest(("scam-shield:" + normalized).toByteArray(Charsets.UTF_8))
        return bytes.take(10).joinToString("") { "%02x".format(it) }
    }

    private fun remember(ctx: Context, key: String, h: String) {
        val p = Prefs.of(ctx)
        val set = LinkedHashSet(p.getStringSet(key, emptySet()) ?: emptySet())
        set.add(h)
        while (set.size > MAX_REMEMBERED) set.remove(set.first())
        p.edit().putStringSet(key, set).apply()
    }

    private fun has(ctx: Context, key: String, h: String) =
        (Prefs.of(ctx).getStringSet(key, emptySet()) ?: emptySet()).contains(h)

    /** Called when a scam message arrives: remember who sent it (hash only). */
    fun rememberScamSender(ctx: Context, sender: String?) {
        if (!looksLikeNumber(sender)) return
        val n = normalize(sender) ?: return
        if (isRegulatedSeries(n)) return
        remember(ctx, KEY_SCAM_SENDERS, hash(n))
    }

    fun block(ctx: Context, raw: String?): Boolean {
        val n = normalize(raw) ?: return false
        if (n.filter { it.isDigit() }.length < 6 || isRegulatedSeries(n)) return false
        remember(ctx, KEY_BLOCKED, hash(n))
        return true
    }

    fun blockHash(ctx: Context, h: String) = remember(ctx, KEY_BLOCKED, h)

    fun blockedCount(ctx: Context) = (Prefs.of(ctx).getStringSet(KEY_BLOCKED, emptySet()) ?: emptySet()).size

    fun clearBlocked(ctx: Context) = Prefs.of(ctx).edit().remove(KEY_BLOCKED).apply()

    fun isBlocked(ctx: Context, raw: String?): Boolean {
        val n = normalize(raw) ?: return false
        return !isRegulatedSeries(n) && has(ctx, KEY_BLOCKED, hash(n))
    }

    /** Risk of an incoming call from [raw], or null if it looks normal. */
    fun check(ctx: Context, raw: String?): CallCheck? {
        val n = normalize(raw) ?: return null
        if (isRegulatedSeries(n)) return null
        val h = hash(n)
        val reasons = ArrayList<String>()
        var high = false
        if (has(ctx, KEY_BLOCKED, h)) { reasons.add("r_blocked"); high = true }
        if (has(ctx, KEY_SCAM_SENDERS, h)) { reasons.add("r_scam_sender"); high = true }
        if (n.startsWith("+") && !n.startsWith("+91")) {
            val cc = n.substring(1)
            if (RISKY_CODES.any { cc.startsWith(it) }) { reasons.add("r_intl_risky"); high = true } else reasons.add("r_intl")
        } else if (n.startsWith("+91") && n.length != 13) {
            reasons.add("r_odd")
        }
        if (reasons.isEmpty()) return null
        return CallCheck(if (high) CallRisk.HIGH else CallRisk.MEDIUM, reasons, h)
    }
}
