// Scam Shield engine: an offline ML model + rule-based red flags.
// The ML model (character n-gram TF-IDF + logistic regression) was trained
// on a synthetic multilingual dataset and exported to assets/model.json.

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;

enum Verdict { scam, suspicious, safe }

class ScamModel {
  final double intercept;
  final Map<String, List<double>> features; // term -> [idf, weight]
  final int nMin, nMax;

  ScamModel._(this.intercept, this.features, this.nMin, this.nMax);

  static Future<ScamModel> load() async {
    final raw = await rootBundle.loadString('assets/model.json');
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final f = <String, List<double>>{};
    (j['features'] as Map<String, dynamic>).forEach((k, v) {
      final l = v as List;
      f[k] = [(l[0] as num).toDouble(), (l[1] as num).toDouble()];
    });
    return ScamModel._((j['intercept'] as num).toDouble(), f,
        j['ngram_min'] as int, j['ngram_max'] as int);
  }

  /// Probability (0..1) that the message is a scam.
  /// Mirrors scikit-learn's char_wb TF-IDF (sublinear tf, L2 norm) + LogReg.
  double score(String text) {
    final t = text.toLowerCase().replaceAll(RegExp(r'\s\s+'), ' ');
    final counts = <String, int>{};
    for (final word in t.trim().split(RegExp(r'\s+'))) {
      if (word.isEmpty) continue;
      final r = ' $word '.runes.toList();
      final len = r.length;
      for (var n = nMin; n <= nMax; n++) {
        var off = 0;
        void add(int o) {
          final g = String.fromCharCodes(r.sublist(o, math.min(o + n, len)));
          counts[g] = (counts[g] ?? 0) + 1;
        }

        add(0);
        while (off + n < len) {
          off++;
          add(off);
        }
        if (off == 0) break; // short word: counted once
      }
    }
    final vals = <String, double>{};
    counts.forEach((g, c) {
      final f = features[g];
      if (f != null) vals[g] = (1 + math.log(c)) * f[0];
    });
    var norm = 0.0;
    for (final v in vals.values) {
      norm += v * v;
    }
    norm = norm == 0 ? 1 : math.sqrt(norm);
    var z = intercept;
    vals.forEach((g, v) => z += v / norm * features[g]![1]);
    return 1 / (1 + math.exp(-z));
  }
}

// ---------------------------------------------------------------------------
// Rule-based red flags (these produce the human-readable "why")
// ---------------------------------------------------------------------------
RegExp _re(String p) => RegExp(p, caseSensitive: false);

final _secret = _re(
    r'\b(otp|o\.t\.p|cvv|cvc|upi pin|m-?pin|atm pin|pin(?!\s*code)|card number|card no|card details|expiry date|net ?banking (password|id|login)|bank password|login password)\b|ओटीपी|पिन(?! ?कोड)|कार्ड नंबर|कार्ड क्रमांक|सीवीवी');
// Asking for bank / card / ID details (account number, IFSC, Aadhaar...).
final _bankInfo = _re(
    r'\b(bank details|bank account|account (number|details|no)|a/c (number|no|details)|ifsc|debit card|credit card|atm card|aadhaar (number|card|no)|pan (number|card|no)|bank info)\b|बैंक (डिटेल|खाता|अकाउंट|की जानकारी)|खाता (नंबर|संख्या)|अकाउंट नंबर|खाते क्रमांक|बँक (तपशील|खाते|डिटेल)|बँकेचा तपशील');
// Verbs that ask you to hand something OVER (not "enter", which genuine OTP messages use).
final _askOut = _re(
    r'\b(share|send|tell|give|forward|provide|submit|reply with|bata|batao|bhej|bhejo|de do|dedo)\b|बताइए|बताएं|बताओ|बता दो|सांगा|सांग|भेजें|भेजो|भेज दो|पाठवा|पाठव|शेयर करें|शेअर करा|दीजिए|द्या');
// A 4-8 digit code: genuine OTP messages contain the code itself.
final _codeNum = RegExp(r'(?<!\d)\d{4,8}(?!\d)');
final _askVerb = _re(
    r'\b(share|send|tell|forward|enter|give|bata|batao|bhej|bhejo|de do)\b|बताइए|बताएं|बताओ|बता दो|सांगा|सांग|भेज|पाठव|डालें|टाका|शेयर कर');
final _noShare = _re(
    r"do not share|don't share|never share|never ask|not share|only with (your|the) (driver|rider|delivery|captain)|share it only|शेयर न करें|शेअर करू नका|सांगू नका|कभी भी|कधीही");
final _url = _re(
    r'(https?://[^\s]+|www\.[^\s]+|\b[a-z0-9-]+(\.[a-z0-9-]+)*\.[a-z]{2,}/[^\s]*|\b[^\s/]+\.apk\b)');
const _trusted = [
  'amazon.in', 'flipkart.com', 'swiggy.com', 'zomato.com', 'myntra.com', 'meesho.com',
  'sbi.co.in', 'onlinesbi.sbi', 'hdfcbank.com', 'icicibank.com', 'axisbank.com',
  'kotak.com', 'pnbindia.in', 'bankofmaharashtra.in', 'irctc.co.in', 'gov.in',
  'nic.in', 'mahadiscom.in', 'npci.org.in', 'play.google.com',
];
final _threat = _re(
    r'\b(block|blocked|suspend|suspended|deactivat\w*|disconnect\w*|arrest\w*|legal action|case (is )?registered|seized)\b|band ho|kaat|बंद|ब्लॉक|काट|गिरफ्तार|अटक|पकड');
final _urgent = _re(
    r'\b(immediately|urgent|urgently|within \d+|24 ?hrs?|24 ?hours|tonight|turant|jaldi|asap)\b|तुरंत|तुरन्त|जल्दी|लगेच|आत्ताच|ताबडतोब|आज रात');
final _money = _re(
    r'\b(processing|registration|joining|security|claim|clearance) (fee|fees|charge|charges|deposit)\b|\bpay (a |the )?(fee|fees|charges?)\b|send (rs|₹)|pay (rs|₹)|bhej do|bharo|फीस भर|फी भर|शुल्क भर|प्रोसेसिंग फी|रजिस्ट्रेशन फीस|नोंदणी फी|भेज दो|पाठव');
final _prize = _re(
    r'\b(win|wins|won|winner|winning|lottery|lucky draw|jackpot|prize|reward|jeete|jeeta|jeeto)\b|congratulations|जीते|जीता|जीतें|जिंकले|जिंका|लॉटरी|इनाम|बक्षीस|लकी ड्रॉ|जैकपॉट|बधाई हो|अभिनंदन');
final _tooGood = _re(
    r'\b(guaranteed|risk.?free|\d{3}% |double your)|गारंटीड|हमखास|kamao|कमाएँ|कमवा|earn rs');
final _imperson = _re(
    r'customer care|officer|executive|customs|police|\bcbi\b|income tax|अधिकारी|कस्टमर केयर|कस्टमर केअर|कस्टम्स|पुलिस|पोलीस');
final _phone = RegExp(r'(?<!\d)[6-9]\d{9}(?!\d)');
final _callWord = _re(r'\b(call|whatsapp|contact)\b|कॉल|संपर्क');
final _download = _re(
    r'\b(download|install|apk)\b|डाउनलोड|इंस्टॉल|इन्स्टॉल');
final _newNumber = _re(
    r"new number|naya number|call mat|don't call|नया नंबर|नवीन नंबर|कॉल मत|कॉल करू नको");

String? _suspiciousLink(String text) {
  for (final m in _url.allMatches(text)) {
    final u = m.group(0)!.toLowerCase();
    final host = u
        .replaceFirst(RegExp(r'^https?://'), '')
        .replaceFirst(RegExp(r'^www\.'), '')
        .split('/')
        .first;
    final ok = _trusted.any((d) => host == d || host.endsWith('.$d'));
    if (!ok) return m.group(0);
  }
  return null;
}

/// Returns the ids of red flags found in the message.
List<String> redFlags(String text) {
  final f = <String>[];
  if (_secret.hasMatch(text) && _askVerb.hasMatch(text) && !_noShare.hasMatch(text)) {
    f.add('secret');
  }
  if (_bankInfo.hasMatch(text) && _askOut.hasMatch(text) && !_noShare.hasMatch(text)) {
    f.add('bankinfo');
  }
  final badLink = _suspiciousLink(text) != null;
  if (badLink) f.add('link');
  if (badLink && _download.hasMatch(text)) f.add('download');
  if (_threat.hasMatch(text)) f.add('threat');
  if (_urgent.hasMatch(text)) f.add('urgent');
  if (_prize.hasMatch(text)) f.add('prize');
  if (_tooGood.hasMatch(text)) f.add('toogood');
  if (_money.hasMatch(text)) f.add('money');
  if (_imperson.hasMatch(text)) f.add('imperson');
  if (_phone.hasMatch(text) && _callWord.hasMatch(text)) f.add('callnow');
  if (_newNumber.hasMatch(text)) f.add('newnumber');
  return f;
}

// Scam type guess (first match wins)
final _types = <String, RegExp>{
  'kyc': _re(r'\b(kyc|pan|aadhaar|netbanking)\b|आधार|पैन|खाता|खाते'),
  'upi': _re(r'\b(refund|upi|approve|collect request)\b|रिफंड|अप्रूव'),
  'job': _re(r'\b(job|part.?time|work from home|naukri)\b|जॉब|नोकरी|नौकरी'),
  'lottery': _re(r'\b(lottery|lucky draw|jackpot|prize|win|won|jeete|jeeto|rummy|teen patti|casino|betting)\b|लॉटरी|लकी ड्रॉ|इनाम|बक्षीस|जीते|जीतें|जिंकले|जिंका'),
  'app': _download,
  'electricity': _re(r'\b(electricity|power|bijli|light)\b|बिजली|वीज'),
  'courier': _re(r'\b(parcel|courier|customs|fedex|arrest)\b|पार्सल|कस्टम्स|गिरफ्तार|अटक'),
  'loan': _re(r'\b(loan|cibil)\b|लोन|कर्ज'),
  'invest': _re(r'\b(stock|trading|crypto|returns|profit|share market)\b|शेयर|शेअर|ट्रेडिंग|परतावा|रिटर्न'),
  'family': _newNumber,
  'otp': _secret,
  'bank': _bankInfo,
};

String? scamType(String text) {
  for (final e in _types.entries) {
    if (e.value.hasMatch(text)) return e.key;
  }
  return null;
}

class Analysis {
  final Verdict verdict;
  final double scamProb;
  final List<String> flags;
  final String? type;
  const Analysis(this.verdict, this.scamProb, this.flags, this.type);
}

const _strong = {'secret', 'link', 'download', 'threat', 'prize', 'newnumber', 'imperson', 'toogood'};

Analysis analyze(ScamModel model, String text) {
  final p = model.score(text);
  final flags = redFlags(text);
  final strong = flags.where(_strong.contains).length;
  Verdict v;
  if (p >= 0.75 || (p >= 0.5 && strong >= 2)) {
    v = Verdict.scam;
  } else if (p >= 0.45 || strong >= 2) {
    v = Verdict.suspicious;
  } else {
    v = Verdict.safe;
  }
  // An explicit demand for a fee / money is never "safe" unless the model is very sure.
  if (v == Verdict.safe && flags.contains('money') && p >= 0.3) {
    v = Verdict.suspicious;
  }
  // A SCAM verdict needs at least one strong red flag (link, OTP request,
  // threat, prize, call-now push...). Without one, the most we say is SUSPICIOUS.
  if (v == Verdict.scam && strong == 0 && !flags.contains('callnow')) {
    v = Verdict.suspicious;
  }
  // Asking you to SEND an OTP / PIN / CVV / card number is always a scam,
  // unless the message is itself a genuine OTP (it contains the code).
  if (flags.contains('secret') && _askOut.hasMatch(text) && !_codeNum.hasMatch(text)) {
    v = Verdict.scam;
  }
  // Asking for bank / card / ID details: suspicious alone, scam with another red flag.
  if (flags.contains('bankinfo') && v != Verdict.scam) {
    v = strong >= 1 ? Verdict.scam : Verdict.suspicious;
  }
  return Analysis(v, p, flags, v == Verdict.safe ? null : scamType(text));
}
