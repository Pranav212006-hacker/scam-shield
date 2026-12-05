import re
"""Regenerates android/ScamCore.kt from lib/engine.dart so the background
checker uses exactly the same rules as the app. Run from the repo root:
    python3 data/gen_kotlin_engine.py
"""
src = open('lib/engine.dart', encoding='utf-8').read()
def pat(name):
    m = re.search(name + r"\s*=\s*_re\(\s*r(['\"])(.*?)\1\)", src, re.S)
    assert m, name
    p = m.group(2)
    assert '"""' not in p and '$' not in p, name
    return p
names = ['_secret','_bankInfo','_askOut','_askVerb','_noShare','_url','_threat','_urgent','_money','_prize','_tooGood','_imperson','_callWord','_download','_newNumber']
phone = re.search(r"final _phone = RegExp\(r'(.*?)'\);", src).group(1)
codenum = re.search(r"final _codeNum = RegExp\(r'(.*?)'\);", src).group(1)
trusted = re.findall(r"'([^']+)'", src.split('const _trusted = [')[1].split('];')[0])
types_block = src.split('final _types = <String, RegExp>{')[1].split('};')[0]
types = []
for line in types_block.strip().splitlines():
    line = line.strip().rstrip(',')
    k = re.match(r"'(\w+)':\s*(.*)", line)
    key, val = k.group(1), k.group(2)
    m = re.match(r"_re\(r'(.*)'\)$", val)
    types.append((key, 'Regex("""%s""", RegexOption.IGNORE_CASE)' % m.group(1) if m else {'_download': 'DOWNLOAD', '_newNumber': 'NEW_NUMBER', '_secret': 'SECRET', '_bankInfo': 'BANK_INFO'}[val]))
const = lambda n: re.sub(r'(?<!^)([A-Z])', r'_\1', n.lstrip('_')).upper()
lines = []
lines.append('''// GENERATED from lib/engine.dart by gen_core.py. Keep both in sync.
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
        private val WS2 = Regex("\\\\s\\\\s+")
        private val WS = Regex("\\\\s+")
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
''')
for n in names:
    lines.append('        private val %s = re("""%s""")' % (const(n), pat(n)))
lines.append('        private val PHONE = Regex("""%s""")' % phone)
lines.append('        private val CODE_NUM = Regex("""%s""")' % codenum)
lines.append('        private val TRUSTED = listOf(%s)' % ', '.join('"%s"' % t for t in trusted))
lines.append('        private val STRONG = setOf("secret", "link", "download", "threat", "prize", "newnumber", "imperson", "toogood")')
lines.append('        private val TYPES = linkedMapOf(')
for k, v in types:
    lines.append('            "%s" to %s,' % (k, v))
lines.append('        )')
lines.append('''
        fun suspiciousLink(text: String): String? {
            for (m in URL.findAll(text)) {
                val host = m.value.lowercase()
                    .replaceFirst(Regex("^https?://"), "")
                    .replaceFirst(Regex("^www\\\\."), "")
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
''')
open('android/ScamCore.kt', 'w', encoding='utf-8').write('\n'.join(lines))
print('ScamCore.kt written')
