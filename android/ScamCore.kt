// GENERATED from lib/engine.dart by gen_core.py. Keep both in sync.
// Scam Shield core: offline TF-IDF + logistic regression model and rule-based red flags.
package com.pranavshimpi.scam_shield

import kotlin.math.exp
import kotlin.math.ln
import kotlin.math.min
import kotlin.math.sqrt

enum class Verdict { SCAM, SUSPICIOUS, SAFE }

class Analysis(val verdict: Verdict, val scamProb: Double, val flags: List<String>, val type: String?)

class ScamCore(
    private val intercept: Double,
    private val nMin: Int,
    private val nMax: Int,
    private val features: Map<String, DoubleArray>, // term -> [idf, weight]
) {
    /** Probability (0..1) that the message is a scam. Mirrors scikit-learn char_wb TF-IDF + LogReg. */
    fun score(text: String): Double {
        val t = text.lowercase().replace(WS2, " ")
        val counts = HashMap<String, Int>()
        for (word in t.trim().split(WS)) {
            if (word.isEmpty()) continue
            val cps = codePoints(" $word ")
            val len = cps.size
            for (n in nMin..nMax) {
                var off = 0
                val add = { o: Int ->
                    val g = String(cps, o, min(o + n, len) - o)
                    counts[g] = (counts[g] ?: 0) + 1
                }
                add(0)
                while (off + n < len) {
                    off++
                    add(off)
                }
                if (off == 0) break
            }
        }
        val vals = HashMap<String, Double>()
        for ((g, c) in counts) {
            val f = features[g] ?: continue
            vals[g] = (1 + ln(c.toDouble())) * f[0]
        }
        var norm = 0.0
        for (v in vals.values) norm += v * v
        norm = if (norm == 0.0) 1.0 else sqrt(norm)
        var z = intercept
        for ((g, v) in vals) z += v / norm * features.getValue(g)[1]
        return 1 / (1 + exp(-z))
    }

    fun analyze(text: String): Analysis {
        val p = score(text)
        val flags = redFlags(text)
        val strong = flags.count { it in STRONG }
        var v = when {
            p >= 0.75 || (p >= 0.5 && strong >= 2) -> Verdict.SCAM
            p >= 0.45 || strong >= 2 -> Verdict.SUSPICIOUS
            else -> Verdict.SAFE
        }
        if (v == Verdict.SAFE && "money" in flags && p >= 0.3) v = Verdict.SUSPICIOUS
        if (v == Verdict.SCAM && strong == 0 && "callnow" !in flags) v = Verdict.SUSPICIOUS
        if ("secret" in flags && ASK_OUT.containsMatchIn(text) && !CODE_NUM.containsMatchIn(text)) v = Verdict.SCAM
        if ("bankinfo" in flags && v != Verdict.SCAM) v = if (strong >= 1) Verdict.SCAM else Verdict.SUSPICIOUS
        return Analysis(v, p, flags, if (v == Verdict.SAFE) null else scamType(text))
    }

    companion object {
        private val WS2 = Regex("\\s\\s+")
        private val WS = Regex("\\s+")
        private fun re(p: String) = Regex(p, RegexOption.IGNORE_CASE)

        // String.codePoints() needs Android 7+, so split into code points by hand.
        private fun codePoints(s: String): IntArray {
            val out = IntArray(s.codePointCount(0, s.length))
            var i = 0
            var k = 0
            while (i < s.length) {
                val c = s.codePointAt(i)
                out[k++] = c
                i += Character.charCount(c)
            }
            return out
        }

        private val SECRET = re("""\b(otp|o\.t\.p|cvv|cvc|upi pin|m-?pin|atm pin|pin(?!\s*code)|card number|card no|card details|expiry date|net ?banking (password|id|login)|bank password|login password)\b|ओटीपी|पिन(?! ?कोड)|कार्ड नंबर|कार्ड क्रमांक|सीवीवी""")
        private val BANK_INFO = re("""\b(bank details|bank account|account (number|details|no)|a/c (number|no|details)|ifsc|debit card|credit card|atm card|aadhaar (number|card|no)|pan (number|card|no)|bank info)\b|बैंक (डिटेल|खाता|अकाउंट|की जानकारी)|खाता (नंबर|संख्या)|अकाउंट नंबर|खाते क्रमांक|बँक (तपशील|खाते|डिटेल)|बँकेचा तपशील""")
        private val ASK_OUT = re("""\b(share|send|tell|give|forward|provide|submit|reply with|bata|batao|bhej|bhejo|de do|dedo)\b|बताइए|बताएं|बताओ|बता दो|सांगा|सांग|भेजें|भेजो|भेज दो|पाठवा|पाठव|शेयर करें|शेअर करा|दीजिए|द्या""")
        private val ASK_VERB = re("""\b(share|send|tell|forward|enter|give|bata|batao|bhej|bhejo|de do)\b|बताइए|बताएं|बताओ|बता दो|सांगा|सांग|भेज|पाठव|डालें|टाका|शेयर कर""")
        private val NO_SHARE = re("""do not share|don't share|never share|never ask|not share|only with (your|the) (driver|rider|delivery|captain)|share it only|शेयर न करें|शेअर करू नका|सांगू नका|कभी भी|कधीही""")
        private val URL = re("""(https?://[^\s]+|www\.[^\s]+|\b[a-z0-9-]+(\.[a-z0-9-]+)*\.[a-z]{2,}/[^\s]*|\b[^\s/]+\.apk\b)""")
        private val THREAT = re("""\b(block|blocked|suspend|suspended|deactivat\w*|disconnect\w*|arrest\w*|legal action|case (is )?registered|seized)\b|band ho|kaat|बंद|ब्लॉक|काट|गिरफ्तार|अटक|पकड""")
        private val URGENT = re("""\b(immediately|urgent|urgently|within \d+|24 ?hrs?|24 ?hours|tonight|turant|jaldi|asap)\b|तुरंत|तुरन्त|जल्दी|लगेच|आत्ताच|ताबडतोब|आज रात""")
        private val MONEY = re("""\b(processing|registration|joining|security|claim|clearance) (fee|fees|charge|charges|deposit)\b|\bpay (a |the )?(fee|fees|charges?)\b|send (rs|₹)|pay (rs|₹)|bhej do|bharo|फीस भर|फी भर|शुल्क भर|प्रोसेसिंग फी|रजिस्ट्रेशन फीस|नोंदणी फी|भेज दो|पाठव""")
        private val PRIZE = re("""\b(win|wins|won|winner|winning|lottery|lucky draw|jackpot|prize|reward|jeete|jeeta|jeeto)\b|congratulations|जीते|जीता|जीतें|जिंकले|जिंका|लॉटरी|इनाम|बक्षीस|लकी ड्रॉ|जैकपॉट|बधाई हो|अभिनंदन""")
        private val TOO_GOOD = re("""\b(guaranteed|risk.?free|\d{3}% |double your)|गारंटीड|हमखास|kamao|कमाएँ|कमवा|earn rs""")
        private val IMPERSON = re("""customer care|officer|executive|customs|police|\bcbi\b|income tax|अधिकारी|कस्टमर केयर|कस्टमर केअर|कस्टम्स|पुलिस|पोलीस""")
        private val CALL_WORD = re("""\b(call|whatsapp|contact)\b|कॉल|संपर्क""")
        private val DOWNLOAD = re("""\b(download|install|apk)\b|डाउनलोड|इंस्टॉल|इन्स्टॉल""")
        private val NEW_NUMBER = re("""new number|naya number|call mat|don't call|नया नंबर|नवीन नंबर|कॉल मत|कॉल करू नको""")
        private val PHONE = Regex("""(?<!\d)[6-9]\d{9}(?!\d)""")
        private val CODE_NUM = Regex("""(?<!\d)\d{4,8}(?!\d)""")
        private val TRUSTED = listOf("amazon.in", "flipkart.com", "swiggy.com", "zomato.com", "myntra.com", "meesho.com", "sbi.co.in", "onlinesbi.sbi", "hdfcbank.com", "icicibank.com", "axisbank.com", "kotak.com", "pnbindia.in", "bankofmaharashtra.in", "irctc.co.in", "gov.in", "nic.in", "mahadiscom.in", "npci.org.in", "play.google.com")
        private val STRONG = setOf("secret", "link", "download", "threat", "prize", "newnumber", "imperson", "toogood")
        private val TYPES = linkedMapOf(
            "kyc" to Regex("""\b(kyc|pan|aadhaar|netbanking)\b|आधार|पैन|खाता|खाते""", RegexOption.IGNORE_CASE),
            "upi" to Regex("""\b(refund|upi|approve|collect request)\b|रिफंड|अप्रूव""", RegexOption.IGNORE_CASE),
            "job" to Regex("""\b(job|part.?time|work from home|naukri)\b|जॉब|नोकरी|नौकरी""", RegexOption.IGNORE_CASE),
            "lottery" to Regex("""\b(lottery|lucky draw|jackpot|prize|win|won|jeete|jeeto|rummy|teen patti|casino|betting)\b|लॉटरी|लकी ड्रॉ|इनाम|बक्षीस|जीते|जीतें|जिंकले|जिंका""", RegexOption.IGNORE_CASE),
            "app" to DOWNLOAD,
            "electricity" to Regex("""\b(electricity|power|bijli|light)\b|बिजली|वीज""", RegexOption.IGNORE_CASE),
            "courier" to Regex("""\b(parcel|courier|customs|fedex|arrest)\b|पार्सल|कस्टम्स|गिरफ्तार|अटक""", RegexOption.IGNORE_CASE),
            "loan" to Regex("""\b(loan|cibil)\b|लोन|कर्ज""", RegexOption.IGNORE_CASE),
            "invest" to Regex("""\b(stock|trading|crypto|returns|profit|share market)\b|शेयर|शेअर|ट्रेडिंग|परतावा|रिटर्न""", RegexOption.IGNORE_CASE),
            "family" to NEW_NUMBER,
            "otp" to SECRET,
            "bank" to BANK_INFO,
        )

        fun suspiciousLink(text: String): String? {
            for (m in URL.findAll(text)) {
                val host = m.value.lowercase()
                    .replaceFirst(Regex("^https?://"), "")
                    .replaceFirst(Regex("^www\\."), "")
                    .split("/").first()
                if (TRUSTED.none { host == it || host.endsWith(".$it") }) return m.value
            }
            return null
        }

        fun redFlags(text: String): List<String> {
            val f = ArrayList<String>()
            if (SECRET.containsMatchIn(text) && ASK_VERB.containsMatchIn(text) && !NO_SHARE.containsMatchIn(text)) f.add("secret")
            if (BANK_INFO.containsMatchIn(text) && ASK_OUT.containsMatchIn(text) && !NO_SHARE.containsMatchIn(text)) f.add("bankinfo")
            val badLink = suspiciousLink(text) != null
            if (badLink) f.add("link")
            if (badLink && DOWNLOAD.containsMatchIn(text)) f.add("download")
            if (THREAT.containsMatchIn(text)) f.add("threat")
            if (URGENT.containsMatchIn(text)) f.add("urgent")
            if (PRIZE.containsMatchIn(text)) f.add("prize")
            if (TOO_GOOD.containsMatchIn(text)) f.add("toogood")
            if (MONEY.containsMatchIn(text)) f.add("money")
            if (IMPERSON.containsMatchIn(text)) f.add("imperson")
            if (PHONE.containsMatchIn(text) && CALL_WORD.containsMatchIn(text)) f.add("callnow")
            if (NEW_NUMBER.containsMatchIn(text)) f.add("newnumber")
            return f
        }

        fun scamType(text: String): String? = TYPES.entries.firstOrNull { it.value.containsMatchIn(text) }?.key
    }
}
