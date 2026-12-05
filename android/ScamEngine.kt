// Loads the trained model (assets/model.json, bundled by Flutter) once and keeps it in memory.
package com.pranavshimpi.scam_shield

import android.content.Context
import org.json.JSONObject

object ScamEngine {
    @Volatile
    private var core: ScamCore? = null

    fun get(ctx: Context): ScamCore {
        core?.let { return it }
        synchronized(this) {
            core?.let { return it }
            val txt = ctx.assets.open("flutter_assets/assets/model.json")
                .bufferedReader(Charsets.UTF_8).use { it.readText() }
            val j = JSONObject(txt)
            val f = j.getJSONObject("features")
            val map = HashMap<String, DoubleArray>(f.length() * 2)
            val keys = f.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                val a = f.getJSONArray(k)
                map[k] = doubleArrayOf(a.getDouble(0), a.getDouble(1))
            }
            val c = ScamCore(j.getDouble("intercept"), j.getInt("ngram_min"), j.getInt("ngram_max"), map)
            core = c
            return c
        }
    }
}

/** Settings and counters. Only switches and numbers are stored - never message text. */
object Prefs {
    private const val NAME = "scam_shield_prefs"
    const val LIVE = "live_enabled"
    const val ALERT_SUSPICIOUS = "alert_suspicious"
    const val SCAM_SOUND = "scam_sound"
    const val SCAM_REPEAT = "scam_repeat"
    const val CALL_PROTECT = "call_protect"
    const val SILENCE_RISKY = "silence_risky"
    const val WATCH_WA_CALLS = "watch_wa_calls"
    const val ONBOARDED = "onboarded"
    const val STAT_CALLS = "stat_calls"
    const val LANG = "lang"
    const val STAT_CHECKED = "stat_checked"
    const val STAT_SCAM = "stat_scam"
    const val STAT_SUSPICIOUS = "stat_suspicious"
    val BOOL_KEYS = setOf(
        LIVE, ALERT_SUSPICIOUS, SCAM_SOUND, SCAM_REPEAT, CALL_PROTECT, SILENCE_RISKY, WATCH_WA_CALLS, ONBOARDED,
        "watch_sms", "watch_whatsapp", "watch_telegram",
    )

    fun of(ctx: Context) = ctx.getSharedPreferences(NAME, Context.MODE_PRIVATE)!!
    fun watchKey(group: String) = "watch_$group"
    fun increment(ctx: Context, key: String) {
        val p = of(ctx)
        p.edit().putInt(key, p.getInt(key, 0) + 1).apply()
    }
}

/** Alert text in English, Hindi and Marathi. */
object Strings {
    private val T: Map<String, Map<String, String>> = mapOf(
        "en" to mapOf(
            "ch_calls" to "Scam call warnings",
            "call_high" to "⚠️ Possible scam call",
            "call_med" to "Unknown international call",
            "wa_call" to "⚠️ Risky WhatsApp call",
            "r_blocked" to "You blocked this number",
            "r_scam_sender" to "This number sent you a scam message",
            "r_intl_risky" to "International number often used for scams",
            "r_intl" to "International number",
            "r_odd" to "Unusual number format",
            "r_wa_video" to "Video call from an unknown number",
            "call_advice" to "Don't share OTP, PIN or bank details. Police never arrest anyone on a call.",
            "act_block" to "Block",
            "act_report" to "Report",
            "blocked_toast" to "Number blocked by Scam Shield",
            "ch_scam_desc" to "Loud alert with sound and vibration when a scam message arrives",
            "ch_scam_quiet" to "Scam alerts (vibrate only)",
            "test_msg" to "Dear Customer, your SBI account will be BLOCKED today due to incomplete KYC. Update now: http://sbi-kyc-update.top/verify",
            "scam" to "⚠️ Likely scam", "suspicious" to "Possibly suspicious",
            "sms" to "SMS", "whatsapp" to "WhatsApp", "telegram" to "Telegram",
            "advice" to "Don't click links, call back, or share OTP. Tap for details.",
            "ch_scam" to "Scam alerts", "ch_sus" to "Suspicious messages (silent)",
            "secret" to "Asks for OTP / PIN", "link" to "Suspicious link", "download" to "Asks to install an app",
            "threat" to "Threatens block / arrest", "urgent" to "Creates urgency", "prize" to "Claims you won a prize",
            "toogood" to "Unrealistic money promise", "money" to "Asks for a fee / money", "imperson" to "Pretends to be an official",
            "callnow" to "Pushes you to call a number", "newnumber" to "\"New number\" trick",
            "bankinfo" to "Asks for bank / card details",
        ),
        "hi" to mapOf(
            "ch_calls" to "धोखाधड़ी कॉल चेतावनी",
            "call_high" to "⚠️ संभावित धोखाधड़ी कॉल",
            "call_med" to "अनजान अंतरराष्ट्रीय कॉल",
            "wa_call" to "⚠️ जोखिम भरी WhatsApp कॉल",
            "r_blocked" to "आपने यह नंबर ब्लॉक किया है",
            "r_scam_sender" to "इसी नंबर ने आपको धोखाधड़ी मैसेज भेजा था",
            "r_intl_risky" to "धोखाधड़ी में अक्सर इस्तेमाल होने वाला विदेशी नंबर",
            "r_intl" to "अंतरराष्ट्रीय नंबर",
            "r_odd" to "असामान्य नंबर",
            "r_wa_video" to "अनजान नंबर से वीडियो कॉल",
            "call_advice" to "OTP, PIN या बैंक जानकारी न बताएं। पुलिस कभी कॉल पर गिरफ्तार नहीं करती।",
            "act_block" to "ब्लॉक",
            "act_report" to "शिकायत",
            "blocked_toast" to "स्कैम शील्ड ने नंबर ब्लॉक किया",
            "ch_scam_desc" to "धोखाधड़ी मैसेज आने पर आवाज़ और वाइब्रेशन के साथ अलर्ट",
            "ch_scam_quiet" to "धोखाधड़ी अलर्ट (सिर्फ वाइब्रेशन)",
            "test_msg" to "प्रिय ग्राहक, अधूरे KYC के कारण आपका SBI खाता आज बंद हो जाएगा। अभी अपडेट करें: http://sbi-kyc-update.top/verify",
            "scam" to "⚠️ संभावित धोखाधड़ी", "suspicious" to "संदिग्ध मैसेज",
            "sms" to "SMS", "whatsapp" to "WhatsApp", "telegram" to "Telegram",
            "advice" to "लिंक न खोलें, वापस कॉल न करें, OTP न बताएं। जानकारी के लिए टैप करें।",
            "ch_scam" to "धोखाधड़ी अलर्ट", "ch_sus" to "संदिग्ध मैसेज (बिना आवाज़)",
            "secret" to "OTP / PIN मांगता है", "link" to "संदिग्ध लिंक", "download" to "ऐप इंस्टॉल करने को कहता है",
            "threat" to "बंद / गिरफ्तारी की धमकी", "urgent" to "जल्दबाज़ी करवाता है", "prize" to "इनाम जीतने का दावा",
            "toogood" to "अविश्वसनीय कमाई का वादा", "money" to "फीस / पैसे मांगता है", "imperson" to "अधिकारी होने का दिखावा",
            "callnow" to "नंबर पर कॉल करने का दबाव", "newnumber" to "\"नया नंबर\" वाली चाल",
            "bankinfo" to "बैंक / कार्ड जानकारी मांगता है",
        ),
        "mr" to mapOf(
            "ch_calls" to "फसवणूक कॉल इशारे",
            "call_high" to "⚠️ संभाव्य फसवणूक कॉल",
            "call_med" to "अनोळखी आंतरराष्ट्रीय कॉल",
            "wa_call" to "⚠️ धोकादायक WhatsApp कॉल",
            "r_blocked" to "तुम्ही हा नंबर ब्लॉक केला आहे",
            "r_scam_sender" to "याच नंबरने तुम्हाला फसवणुकीचा मेसेज पाठवला होता",
            "r_intl_risky" to "फसवणुकीसाठी वारंवार वापरला जाणारा परदेशी नंबर",
            "r_intl" to "आंतरराष्ट्रीय नंबर",
            "r_odd" to "असामान्य नंबर",
            "r_wa_video" to "अनोळखी नंबरवरून व्हिडिओ कॉल",
            "call_advice" to "OTP, PIN किंवा बँक तपशील सांगू नका. पोलीस कधीही कॉलवर अटक करत नाहीत.",
            "act_block" to "ब्लॉक",
            "act_report" to "तक्रार",
            "blocked_toast" to "स्कॅम शील्डने नंबर ब्लॉक केला",
            "ch_scam_desc" to "फसवणुकीचा मेसेज आल्यावर आवाज आणि व्हायब्रेशनसह अलर्ट",
            "ch_scam_quiet" to "फसवणूक अलर्ट (फक्त व्हायब्रेशन)",
            "test_msg" to "प्रिय ग्राहक, अपूर्ण KYC मुळे तुमचे SBI खाते आज बंद होईल. आत्ताच अपडेट करा: http://sbi-kyc-update.top/verify",
            "scam" to "⚠️ संभाव्य फसवणूक", "suspicious" to "संशयास्पद मेसेज",
            "sms" to "SMS", "whatsapp" to "WhatsApp", "telegram" to "Telegram",
            "advice" to "लिंक उघडू नका, परत कॉल करू नका, OTP सांगू नका. माहितीसाठी टॅप करा.",
            "ch_scam" to "फसवणूक अलर्ट", "ch_sus" to "संशयास्पद मेसेज (आवाजाशिवाय)",
            "secret" to "OTP / PIN मागतो", "link" to "संशयास्पद लिंक", "download" to "ॲप इंस्टॉल करायला सांगतो",
            "threat" to "बंद / अटकेची धमकी", "urgent" to "घाई करायला लावतो", "prize" to "बक्षीस जिंकल्याचा दावा",
            "toogood" to "अवास्तव कमाईचे आश्वासन", "money" to "फी / पैसे मागतो", "imperson" to "अधिकारी असल्याचे भासवतो",
            "callnow" to "नंबरवर कॉल करायला दबाव", "newnumber" to "\"नवीन नंबर\" युक्ती",
            "bankinfo" to "बँक / कार्ड तपशील मागतो",
        ),
    )

    fun t(lang: String, key: String): String = T[lang]?.get(key) ?: T.getValue("en")[key] ?: ""
}
